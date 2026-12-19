// Private worker control. Every route requires a bearer credential, even on
// loopback. A timeout does not cancel a request already handed to the actor.
use control::{Teller, open_door};
use std::sync::mpsc::RecvTimeoutError;

mod control {
    use serde_json::{Value, json};
    use spr_hasher::{Hasher, Sha256};
    use std::io::{self, BufRead, BufReader, Read, Write};
    use std::net::{Shutdown, SocketAddr, TcpListener, TcpStream};
    use std::path::Path;
    use std::sync::Arc;
    use std::sync::atomic::{AtomicUsize, Ordering};
    use std::sync::mpsc::{Receiver, Sender, SyncSender, channel, sync_channel};
    use std::time::{Duration, Instant};

    const ROUTES: [(&str, &str); 7] = [
        ("GET", "/status"),
        ("POST", "/quote"),
        ("POST", "/market"),
        ("POST", "/register"),
        ("POST", "/claim"),
        ("POST", "/opening"),
        ("POST", "/work"),
    ];
    const HEAD_LIMIT: usize = 8192;
    const BODY_LIMIT: usize = 16384;
    const IN_FLIGHT: usize = 64;
    const IO_LIMIT: Duration = Duration::from_secs(10);
    const REPLY_LIMIT: Duration = Duration::from_secs(220);

    pub(super) struct Asked {
        pub(super) door: String,
        pub(super) body: Value,
        pub(super) tell: Teller<Value>,
    }

    // The slot stays occupied while either the socket OR the queued action
    // exists. Timed-out work must not create an unbounded queue of replies.
    struct Slot(Arc<AtomicUsize>);
    impl Slot {
        fn acquire(count: &Arc<AtomicUsize>) -> Option<Arc<Self>> {
            count
                .fetch_update(Ordering::AcqRel, Ordering::Acquire, |n| {
                    (n < IN_FLIGHT).then_some(n + 1)
                })
                .ok()?;
            Some(Arc::new(Self(Arc::clone(count))))
        }
    }
    impl Drop for Slot {
        fn drop(&mut self) {
            self.0.fetch_sub(1, Ordering::AcqRel);
        }
    }

    pub(super) struct Teller<T>(Sender<T>, Arc<Slot>);
    impl<T> Teller<T> {
        pub(super) fn send(self, value: T) -> Result<(), std::sync::mpsc::SendError<T>> {
            self.0.send(value)
        }
    }

    fn loopback(at: &str) -> Option<SocketAddr> {
        at.parse::<SocketAddr>()
            .ok()
            .filter(|a| a.ip().is_loopback())
    }

    // Keep only the digest at the listener. No caller-supplied text, secret
    // file path, credential or request body is included in transport errors.
    struct Credential([u8; 32]);
    impl Credential {
        fn from_token(bytes: &[u8]) -> Option<Self> {
            if bytes.len() != 64 || !bytes.iter().all(|b| matches!(b, b'0'..=b'9' | b'a'..=b'f')) {
                return None;
            }
            Sha256::hashv(&[bytes]).ok().map(Self)
        }
        fn accepts(&self, header: &str) -> bool {
            let Some(other) = header
                .strip_prefix("Bearer ")
                .and_then(|token| Self::from_token(token.as_bytes()))
            else {
                return false;
            };
            let mut diff = 0u8;
            for (a, b) in self.0.iter().zip(other.0) {
                diff |= *a ^ b;
            }
            std::hint::black_box(diff) == 0
        }

        #[cfg(target_os = "linux")]
        fn load(path: &Path) -> Option<Self> {
            use std::os::unix::fs::{MetadataExt, OpenOptionsExt};
            if !path.is_absolute() || path.canonicalize().ok()? != path {
                return None;
            }
            let status = std::fs::read_to_string("/proc/self/status").ok()?;
            let uid = status
                .lines()
                .find(|line| line.starts_with("Uid:"))?
                .split_ascii_whitespace()
                .nth(2)?
                .parse::<u32>()
                .ok()?;
            // O_NOFOLLOW | O_NONBLOCK on Linux x86_64. The latter prevents a
            // replaced FIFO from stalling startup before fstat can reject it.
            let file = std::fs::OpenOptions::new()
                .read(true)
                .custom_flags(0x20000 | 0x800)
                .open(path)
                .ok()?;
            let meta = file.metadata().ok()?;
            if !meta.is_file()
                || meta.uid() != uid
                || meta.nlink() != 1
                || !matches!(meta.mode() & 0o7777, 0o400 | 0o600)
                || !matches!(meta.len(), 64 | 65)
            {
                return None;
            }
            let mut bytes = vec![];
            file.take(66).read_to_end(&mut bytes).ok()?;
            if bytes.len() as u64 != meta.len() {
                return None;
            }
            Self::from_token(bytes.strip_suffix(b"\n").unwrap_or(&bytes))
        }

        #[cfg(not(target_os = "linux"))]
        fn load(_: &Path) -> Option<Self> {
            None
        }
    }

    struct DeadlineReader<'a>(&'a TcpStream, Instant);
    impl Read for DeadlineReader<'_> {
        fn read(&mut self, buf: &mut [u8]) -> io::Result<usize> {
            let left = self.1.saturating_duration_since(Instant::now());
            if left.is_zero() {
                return Err(io::ErrorKind::TimedOut.into());
            }
            self.0.set_read_timeout(Some(left))?;
            self.0.read(buf)
        }
    }

    fn parse(
        reader: &mut impl BufRead,
        local: SocketAddr,
        auth: &Credential,
    ) -> Result<(String, Value), u16> {
        let mut remaining = HEAD_LIMIT;
        let mut request = None;
        let (mut length, mut host, mut authorized) = (None, false, None);
        loop {
            let mut line = String::new();
            let n = reader
                .by_ref()
                .take(remaining as u64 + 1)
                .read_line(&mut line)
                .map_err(|_| 400u16)?;
            remaining = remaining.checked_sub(n).ok_or(431u16)?;
            let line = line.strip_suffix("\r\n").ok_or(400u16)?;
            if !line.bytes().all(|b| (0x20..=0x7e).contains(&b)) {
                return Err(400);
            }
            if request.is_none() {
                let mut parts = line.split(' ');
                let method = parts.next().ok_or(400u16)?;
                let path = parts.next().ok_or(400u16)?;
                if parts.next() != Some("HTTP/1.1") || parts.next().is_some() {
                    return Err(400);
                }
                request = Some((method.to_owned(), path.to_owned()));
                continue;
            }
            if line.is_empty() {
                break;
            }
            let (field, value) = line.split_once(':').ok_or(400u16)?;
            if field.is_empty()
                || !field
                    .bytes()
                    .all(|b| b.is_ascii_alphanumeric() || b == b'-')
            {
                return Err(400);
            }
            let value = value.trim();
            match field.to_ascii_lowercase().as_str() {
                "host" => {
                    if host || loopback(value) != Some(local) {
                        return Err(400);
                    }
                    host = true;
                }
                "authorization" => {
                    if authorized.is_some() {
                        return Err(400);
                    }
                    authorized = Some(auth.accepts(value));
                }
                "content-length" => {
                    if length.is_some()
                        || value.is_empty()
                        || !value.bytes().all(|b| b.is_ascii_digit())
                    {
                        return Err(400);
                    }
                    length = Some(value.parse::<usize>().map_err(|_| 400u16)?);
                }
                "transfer-encoding" | "expect" | "upgrade" | "origin" | "sec-fetch-site" => {
                    return Err(400);
                }
                _ => {}
            }
        }
        if !host {
            return Err(400);
        }
        if authorized != Some(true) {
            return Err(401);
        }
        let (method, path) = request.ok_or(400u16)?;
        if !ROUTES.contains(&(method.as_str(), path.as_str())) {
            return Err(404);
        }
        if method == "POST" && length.is_none() {
            return Err(400);
        }
        let length = length.unwrap_or_default();
        if length > BODY_LIMIT {
            return Err(413);
        }
        if method == "GET" && length != 0 {
            return Err(400);
        }
        let mut bytes = vec![0; length];
        reader.read_exact(&mut bytes).map_err(|_| 400u16)?;
        let body = if length == 0 {
            json!({})
        } else {
            serde_json::from_slice::<Value>(&bytes)
                .ok()
                .filter(Value::is_object)
                .ok_or(400u16)?
        };
        Ok((path, body))
    }

    fn answer(status: u16, result: Option<Value>) -> Vec<u8> {
        let (reason, word) = match status {
            200 => ("OK", "OK"),
            400 => ("Bad Request", "NOT-A-QUESTION"),
            401 => ("Unauthorized", "UNAUTHORIZED"),
            404 => ("Not Found", "NO-SUCH-DOOR"),
            413 => ("Payload Too Large", "NOT-A-QUESTION"),
            431 => ("Request Header Fields Too Large", "NOT-A-QUESTION"),
            504 => ("Gateway Timeout", "OUTCOME-UNKNOWN"),
            _ => ("Service Unavailable", "NOT-NOW"),
        };
        let text = result.unwrap_or_else(|| json!({"said": word})).to_string();
        let challenge = if status == 401 {
            "WWW-Authenticate: Bearer\r\n"
        } else {
            ""
        };
        format!("HTTP/1.1 {status} {reason}\r\n{challenge}Content-Type: application/json\r\nCache-Control: no-store\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{text}", text.len()).into_bytes()
    }

    fn dispatch(
        request: Result<(String, Value), u16>,
        queue: &SyncSender<Asked>,
        slot: &Arc<Slot>,
        timeout: Duration,
    ) -> Vec<u8> {
        let (door, body) = match request {
            Ok(valid) => valid,
            Err(status) => return answer(status, None),
        };
        let (tell, told) = channel();
        let job = Asked {
            door,
            body,
            tell: Teller(tell, Arc::clone(slot)),
        };
        if queue.try_send(job).is_err() {
            return answer(503, None);
        }
        match told.recv_timeout(timeout) {
            Ok(value) => answer(200, Some(value)),
            Err(_) => answer(504, None),
        }
    }

    fn serve_one(
        mut stream: TcpStream,
        local: SocketAddr,
        queue: SyncSender<Asked>,
        slot: Arc<Slot>,
        auth: Arc<Credential>,
    ) {
        let request = parse(
            &mut BufReader::new(DeadlineReader(&stream, Instant::now() + IO_LIMIT)),
            local,
            &auth,
        );
        let response = dispatch(request, &queue, &slot, REPLY_LIMIT);
        let mut data = response.as_slice();
        let end = Instant::now() + IO_LIMIT;
        while !data.is_empty() {
            let left = end.saturating_duration_since(Instant::now());
            if left.is_zero() || stream.set_write_timeout(Some(left)).is_err() {
                break;
            }
            match stream.write(data) {
                Ok(0) | Err(_) => break,
                Ok(n) => data = &data[n..],
            }
        }
        let _ = stream.shutdown(Shutdown::Write);
    }

    pub(super) fn open_door(at: &str) -> (String, Receiver<Asked>) {
        let local = loopback(at).expect("control listener requires a numeric loopback address");
        let auth = Arc::new(
            std::env::var_os("GHOST_DOOR_TOKEN_FILE")
                .and_then(|path| Credential::load(Path::new(&path)))
                .expect("a private control token file is required"),
        );
        let listener = TcpListener::bind(local).expect("control listener unavailable");
        let local = listener
            .local_addr()
            .expect("control socket address unavailable");
        let (queue, asked) = sync_channel(IN_FLIGHT);
        let count = Arc::new(AtomicUsize::new(0));
        std::thread::spawn(move || {
            for incoming in listener.incoming() {
                let Ok(mut stream) = incoming else {
                    std::thread::sleep(Duration::from_millis(100));
                    continue;
                };
                if !stream.peer_addr().is_ok_and(|peer| peer.ip().is_loopback()) {
                    continue;
                }
                let Some(slot) = Slot::acquire(&count) else {
                    if stream.set_nonblocking(true).is_ok() {
                        let _ = stream.write(&answer(503, None));
                    }
                    continue;
                };
                let (queue, auth) = (queue.clone(), Arc::clone(&auth));
                let _ = std::thread::Builder::new()
                    .spawn(move || serve_one(stream, local, queue, slot, auth));
            }
        });
        (local.to_string(), asked)
    }

    #[cfg(test)]
    mod control_tests {
        use super::*;

        fn parse_test(token: &str, head: &str, body: &str) -> Result<(String, Value), u16> {
            let at = loopback("127.0.0.1:8080").unwrap();
            let auth = Credential::from_token("a".repeat(64).as_bytes()).unwrap();
            let text = format!("POST /work HTTP/1.1\r\nHost: {at}\r\n{token}{head}\r\n{body}");
            parse(&mut text.as_bytes(), at, &auth)
        }

        #[test]
        fn numeric_loopback_only() {
            for at in ["127.0.0.1:0", "[::1]:8000"] {
                assert!(loopback(at).is_some());
            }
            for at in ["0.0.0.0:9000", "[::]:0", "localhost:0", "192.0.2.12:8080"] {
                assert!(loopback(at).is_none());
            }
        }

        #[test]
        fn authenticate_before_dispatch() {
            let valid = format!("Authorization: Bearer {}\r\n", "a".repeat(64));
            let size = "Content-Length: 2\r\n";
            let parsed = parse_test(&valid, size, "{}").unwrap();
            assert_eq!(parsed, ("/work".to_owned(), json!({})));
            for wrong in [
                String::new(),
                valid.replace("Bearer", "Other"),
                valid.replace("aa", "ab"),
            ] {
                assert_eq!(parse_test(&wrong, size, "{}"), Err(401));
            }
            assert_eq!(parse_test(&valid, size, "[]"), Err(400));
            assert_eq!(
                parse_test(&valid, "Content-Length: 16385\r\n", ""),
                Err(413)
            );
            assert_eq!(
                parse_test(&valid, &format!("X: {}\r\n", "z".repeat(HEAD_LIMIT)), ""),
                Err(431)
            );
            for extra in [
                valid.as_str(),
                "Origin: null\r\n",
                "Transfer-Encoding: chunked\r\n",
                size,
                "Host: example.invalid\r\n",
                "Content-Length : 2\r\n",
                "Upgrade: test\r\n",
            ] {
                assert_eq!(
                    parse_test(&valid, &format!("{extra}{size}"), "{}"),
                    Err(400)
                );
            }
            assert_eq!(parse_test(&valid, size, "{"), Err(400));
        }

        #[test]
        fn timed_out_action_holds_capacity_until_worker_finishes() {
            let count = Arc::new(AtomicUsize::new(0));
            let slot = Slot::acquire(&count).unwrap();
            let (queue, receiver) = sync_channel(1);
            let request = || Ok(("/work".to_owned(), json!({})));
            let timeout = Duration::from_millis(5);
            let response = dispatch(request(), &queue, &slot, timeout);
            assert!(response.starts_with(b"HTTP/1.1 504 "));
            assert!(response.ends_with(br#"{"said":"OUTCOME-UNKNOWN"}"#));
            assert!(dispatch(request(), &queue, &slot, timeout).starts_with(b"HTTP/1.1 503 "));
            drop(slot);
            assert_eq!(count.load(Ordering::Acquire), 1);
            assert!(receiver.try_recv().unwrap().tell.send(json!({})).is_err());
            assert_eq!(count.load(Ordering::Acquire), 0);
        }

        #[cfg(target_os = "linux")]
        #[test]
        fn require_private_regular_file() {
            use std::os::unix::fs::{OpenOptionsExt, PermissionsExt, symlink};
            let dir =
                std::env::temp_dir().join(format!("ghost-control-test-{}", std::process::id()));
            std::fs::create_dir(&dir).unwrap();
            let file = dir.join("token");
            let token = "b".repeat(64);
            let mut out = std::fs::OpenOptions::new()
                .write(true)
                .create_new(true)
                .mode(0o600)
                .open(&file)
                .unwrap();
            writeln!(out, "{token}").unwrap();
            drop(out);
            assert!(
                Credential::load(&file)
                    .unwrap()
                    .accepts(&format!("Bearer {token}"))
            );
            let alias = dir.join("alias");
            symlink(&file, &alias).unwrap();
            assert!(Credential::load(&alias).is_none());
            std::fs::remove_file(&alias).unwrap();
            std::fs::hard_link(&file, &alias).unwrap();
            assert!(Credential::load(&file).is_none());
            std::fs::remove_file(&alias).unwrap();
            std::fs::set_permissions(&file, std::fs::Permissions::from_mode(0o644)).unwrap();
            assert!(Credential::load(&file).is_none());
            std::fs::remove_file(&file).unwrap();
            std::fs::remove_dir(&dir).unwrap();
        }
    }
}
