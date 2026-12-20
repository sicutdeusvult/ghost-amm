use super::super::CIRCUITS;
use super::*;
use serde_json::{Value, json};

#[derive(Debug, Default)]
struct Recorder {
    requests: Mutex<Vec<HttpRequest>>,
    ticket: Option<Vec<u8>>,
    proof_status: Option<StatusCode>,
    wire: Option<&'static str>,
}

impl BlockingHttpClient for Recorder {
    fn send(&self, req: HttpRequest) -> Result<HttpResponse, ApiError> {
        assert!(req.body_limit.unwrap() <= MAX_BYTES);
        assert!(req.timeout.unwrap() <= MAX_WAIT);
        let mut res = HttpResponse {
            status: StatusCode::OK,
            headers: HeaderMap::new(),
            body: vec![1; 64],
        };
        if req.url == TICKET {
            res.body = self
                .ticket
                .clone()
                .unwrap_or_else(|| json!({"ticket": "ab".repeat(32)}).to_string().into_bytes());
        } else if req.url.ends_with("/proving-keys") || req.method == Method::POST {
            res.headers.insert(
                "spr-tee",
                HeaderValue::from_static(self.wire.unwrap_or("v1")),
            );
            if req.method == Method::POST {
                res.status = self.proof_status.unwrap_or(StatusCode::OK);
            }
        }
        self.requests.lock().unwrap().push(req);
        Ok(res)
    }
}

fn catalog() -> HttpRequest {
    let mut req = HttpRequest::get(format!("{BASE}/proving-keys"));
    req.headers.insert("spr-tee", "v1".parse().unwrap());
    req.headers
        .insert("spr-tee-enc", "a".repeat(64).parse().unwrap());
    req.headers
        .insert("spr-tee-ciphertext", "b".repeat(32).parse().unwrap());
    req
}

fn start(http: Recorder, pin: Option<&Circuit>) -> Relay<Recorder> {
    let relay = Relay::new(http, pin);
    relay.send(HttpRequest::get(SDK_POLICY)).unwrap();
    relay
        .send(HttpRequest::get(format!(
            "{BASE}/attestation?nonce={}",
            "d".repeat(64)
        )))
        .unwrap();
    relay
}

fn ready(http: Recorder, pin: Option<&Circuit>) -> Relay<Recorder> {
    let relay = start(http, pin);
    relay.send(catalog()).unwrap();
    relay
}

fn proof(pin: &Circuit) -> HttpRequest {
    let mut req = HttpRequest::new(Method::POST, format!("{BASE}{}", pin.route()));
    req.headers.insert("spr-tee", "v1".parse().unwrap());
    req.headers
        .insert("spr-tee-enc", "c".repeat(64).parse().unwrap());
    req.headers
        .insert("content-type", "application/octet-stream".parse().unwrap());
    req.headers.insert("x-sync", "true".parse().unwrap());
    req.body.extend_from_slice(&[43; 64]);
    req
}

#[test]
fn one_ticket_exact_ciphertext_route_and_no_replay() {
    for pin in &CIRCUITS {
        let relay = ready(Recorder::default(), Some(pin));
        relay.send(proof(pin)).unwrap();
        assert!(relay.send(proof(pin)).is_err());
        let calls = relay.http.requests.lock().unwrap();
        assert_eq!(calls.len(), 5);
        assert_eq!(calls[0].url, RELAY_POLICY);
        assert_eq!(calls[3].url, TICKET);
        assert_eq!(calls[3].method, Method::POST);
        assert_eq!(calls[3].headers.len(), 1);
        assert_eq!(
            serde_json::from_slice::<Value>(&calls[3].body).unwrap(),
            json!({
                "route":pin.route(),
                "digest":"ecd35069b1fc8554cc74a5a0e198f4bb6cf4d9211b2ea2c52f3c225c114bc9f1"
            })
        );
        assert_eq!(calls[4].url, format!("{BASE}{}", pin.route()));
        assert_eq!(&calls[4].body[..], &[43; 64]);
        assert_eq!(calls[4].headers["x-proof-ticket"], "ab".repeat(32));
        assert!(calls[4].headers["x-proof-ticket"].is_sensitive());
    }
}

#[test]
fn preflight_and_unexpected_calls_cannot_submit_or_get_a_ticket() {
    let pin = &CIRCUITS[0];
    let relay = ready(Recorder::default(), None);
    assert!(relay.send(proof(pin)).is_err());
    assert_eq!(relay.http.requests.lock().unwrap().len(), 3);
    let relay = Relay::new(Recorder::default(), Some(pin));
    assert!(relay.send(proof(pin)).is_err());
    assert!(relay.send(HttpRequest::get(SDK_POLICY)).is_err());
    assert!(relay.http.requests.lock().unwrap().is_empty());
    let relay = Relay::new(Recorder::default(), Some(pin));
    relay.send(HttpRequest::get(SDK_POLICY)).unwrap();
    assert!(
        relay
            .send(HttpRequest::get(format!("{BASE}/attestation?nonce=00&x=1")))
            .is_err()
    );
    assert_eq!(relay.http.requests.lock().unwrap().len(), 1);
    let relay = start(Recorder::default(), Some(pin));
    let mut req = catalog();
    req.headers.remove("spr-tee-ciphertext");
    assert!(relay.send(req).is_err());
    assert_eq!(relay.http.requests.lock().unwrap().len(), 2);
    let http = Recorder {
        wire: Some("v2"),
        ..Default::default()
    };
    assert!(start(http, Some(pin)).send(catalog()).is_err());
}

#[test]
fn reject_plaintext_queue_bad_destination_and_oversize_before_ticket() {
    let pin = &CIRCUITS[0];
    for change in [
        |r: &mut HttpRequest| {
            r.headers
                .insert("content-type", "application/json".parse().unwrap());
        },
        |r: &mut HttpRequest| {
            r.headers.insert("x-async", "true".parse().unwrap());
        },
        |r: &mut HttpRequest| {
            r.headers.insert("x-sync", "false".parse().unwrap());
        },
        |r: &mut HttpRequest| {
            r.headers.insert("spr-tee", "v2".parse().unwrap());
        },
        |r: &mut HttpRequest| {
            r.headers
                .insert("spr-tee-enc", "0".repeat(64).parse().unwrap());
        },
        |r: &mut HttpRequest| {
            r.headers.append("spr-tee", "v1".parse().unwrap());
        },
        |r: &mut HttpRequest| {
            r.headers
                .insert("x-proof-ticket", "forged".parse().unwrap());
        },
        |r: &mut HttpRequest| {
            r.url.push_str("?override");
        },
        |r: &mut HttpRequest| {
            r.url = "https://example.invalid".into();
        },
        |r: &mut HttpRequest| {
            r.url = proof(&CIRCUITS[1]).url;
        },
        |r: &mut HttpRequest| {
            r.body.truncate(16);
        },
        |r: &mut HttpRequest| {
            r.body.resize(MAX_BYTES + 1, 0);
        },
    ] {
        let relay = ready(Recorder::default(), Some(pin));
        let mut req = proof(pin);
        change(&mut req);
        assert!(relay.send(req).is_err());
        assert!(relay.send(proof(pin)).is_err());
        assert_eq!(relay.http.requests.lock().unwrap().len(), 3);
    }
}

#[test]
fn malformed_ticket_or_http_failure_spends_session_without_retry() {
    let pin = &CIRCUITS[0];
    for bad in [
        vec![0; 513],
        b"{}".to_vec(),
        json!({"ticket":"z".repeat(64)}).to_string().into_bytes(),
        json!({"ticket":"a".repeat(63)}).to_string().into_bytes(),
        format!(
            r#"{{"ticket":"{}","ticket":"{}"}}"#,
            "a".repeat(64),
            "b".repeat(64)
        )
        .into_bytes(),
    ] {
        let http = Recorder {
            ticket: Some(bad),
            ..Default::default()
        };
        let relay = ready(http, Some(pin));
        assert!(relay.send(proof(pin)).is_err());
        assert!(relay.send(proof(pin)).is_err());
        assert_eq!(relay.http.requests.lock().unwrap().len(), 4);
    }
    for status in [
        StatusCode::ACCEPTED,
        StatusCode::TEMPORARY_REDIRECT,
        StatusCode::TOO_MANY_REQUESTS,
        StatusCode::SERVICE_UNAVAILABLE,
    ] {
        let http = Recorder {
            proof_status: Some(status),
            ..Default::default()
        };
        let relay = ready(http, Some(pin));
        assert!(relay.send(proof(pin)).is_err());
        assert!(relay.send(proof(pin)).is_err());
        assert_eq!(relay.http.requests.lock().unwrap().len(), 5);
    }
}

// Exercise the SDK's real BlockingHttpClient implementation. A recorder
// alone cannot establish that the sensitive ticket reaches the HTTP wire.
#[test]
fn http_ticket_and_proof() {
    use std::io::{BufRead, BufReader, Read, Write};
    use std::net::TcpListener;
    use std::time::Instant;

    #[derive(Debug)]
    struct Loopback(std::net::SocketAddr, Client);

    impl BlockingHttpClient for Loopback {
        fn send(&self, mut req: HttpRequest) -> Result<HttpResponse, ApiError> {
            let path = req
                .url
                .strip_prefix("https://privacycash.fun/")
                .ok_or_else(refused)?;
            req.url = format!("http://{}/{path}", self.0);
            req.timeout = Some(Duration::from_secs(5));
            self.1.send(req)
        }
    }

    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let local = listener.local_addr().unwrap();
    listener.set_nonblocking(true).unwrap();
    let pin = &CIRCUITS[0];
    let path = pin.route();
    let server = std::thread::spawn(move || {
        let deadline = Instant::now() + Duration::from_secs(10);
        for permit in [true, false] {
            let mut socket = loop {
                match listener.accept() {
                    Ok((socket, _)) => break socket,
                    Err(e)
                        if e.kind() == std::io::ErrorKind::WouldBlock
                            && Instant::now() < deadline =>
                    {
                        std::thread::sleep(Duration::from_millis(5))
                    }
                    _ => panic!("missing local request"),
                }
            };
            socket.set_nonblocking(false).unwrap();
            socket
                .set_read_timeout(Some(Duration::from_secs(5)))
                .unwrap();
            let mut input = BufReader::new((&socket).take(4096));
            let mut h = String::new();
            while !h.ends_with("\r\n\r\n") {
                assert!(input.read_line(&mut h).unwrap() > 0);
            }
            let length = h
                .lines()
                .find_map(|s| s.strip_prefix("content-length: "))
                .unwrap()
                .parse::<usize>()
                .unwrap();
            assert!(length <= 512);
            let mut body = vec![0; length];
            input.read_exact(&mut body).unwrap();
            let (payload, extra) = if permit {
                assert!(h.starts_with("POST /api/proof-ticket HTTP/1.1"));
                assert!(h.lines().any(|s| s == "content-type: application/json"));
                assert_eq!(
                    serde_json::from_slice::<Value>(&body).unwrap(),
                    json!({
                        "route":path,
                        "digest":"ecd35069b1fc8554cc74a5a0e198f4bb6cf4d9211b2ea2c52f3c225c114bc9f1"
                    })
                );
                (json!({"ticket":"ab".repeat(32)}).to_string(), "")
            } else {
                assert!(h.starts_with(&format!("POST /api/helius/v1/spr{path} HTTP/1.1")));
                for field in [
                    "x-sync: true",
                    "content-type: application/octet-stream",
                    "spr-tee: v1",
                    &format!("spr-tee-enc: {}", "c".repeat(64)),
                    &format!("x-proof-ticket: {}", "ab".repeat(32)),
                ] {
                    assert_eq!(h.lines().filter(|line| *line == field).count(), 1);
                }
                assert_eq!(body, vec![43u8; 64]);
                ("a".repeat(64), "spr-tee: v1\r\n")
            };
            write!(
                socket,
                "HTTP/1.1 200 OK\r\nContent-Length: {}\r\nConnection: close\r\n{}\r\n{}",
                payload.len(),
                extra,
                payload
            )
            .unwrap();
        }
    });
    let local = Loopback(
        local,
        Client::builder()
            .no_proxy()
            .http1_only()
            .redirect(reqwest::redirect::Policy::none())
            .retry(reqwest::retry::never())
            .build()
            .unwrap(),
    );
    let relay = Relay {
        http: local,
        phase: Mutex::new(Phase::Proof),
        route: Some(pin.route()),
    };
    relay.send(proof(pin)).unwrap();
    server.join().unwrap();
}
