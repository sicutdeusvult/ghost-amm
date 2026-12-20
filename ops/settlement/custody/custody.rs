// Included only in the staged Linux worker and its dedicated signer.
#[cfg(not(target_os = "linux"))]
compile_error!("fee custody requires Linux peer credentials and memory protection");

mod custody {
    use super::*;
    use ed25519_dalek::{Signature, VerifyingKey};
    use std::{
        env::var,
        fs::{File, OpenOptions},
        io::{self, Read, Write},
        net::Shutdown,
        os::{
            fd::AsRawFd,
            unix::{
                fs::{MetadataExt, OpenOptionsExt},
                net::UnixStream,
            },
        },
        time::Duration,
    };
    use zeroize::Zeroizing;

    pub const MAX_MESSAGE: usize = 4096 - 64;
    const PROGRAM: &str = "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp";

    pub fn own_uid() -> u32 {
        // SAFETY: geteuid has no arguments or preconditions.
        unsafe { libc::geteuid() }
    }

    pub fn protect() {
        assert_ne!(own_uid(), 0, "use a dedicated unprivileged account");
        assert_eq!(env().app.to_string(), PROGRAM, "wrong settlement program");
        let zero = libc::rlimit {
            rlim_cur: 0,
            rlim_max: 0,
        };
        // SAFETY: prctl takes only scalar arguments here; zero is a valid rlimit.
        unsafe {
            assert_eq!(libc::prctl(libc::PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0), 0);
            assert_eq!(libc::prctl(libc::PR_SET_DUMPABLE, 0, 0, 0, 0), 0);
            assert_eq!(libc::setrlimit(libc::RLIMIT_CORE, &zero), 0);
            assert_eq!(
                libc::mlockall(libc::MCL_CURRENT | libc::MCL_FUTURE),
                0,
                "locked memory required"
            );
        }
    }

    pub fn setting(name: &str) -> String {
        var(name).unwrap_or_else(|_| panic!("missing {name}"))
    }

    pub fn public(name: &str) -> Pubkey {
        let value = setting(name);
        let id = value.parse::<Pubkey>().expect("invalid public key");
        assert!(
            id != Pubkey::default() && value == id.to_string(),
            "public key required"
        );
        id
    }

    pub fn payer() -> Pubkey {
        let key = public("GHOST_FEE_PAYER");
        let vk = VerifyingKey::from_bytes(&key.to_bytes()).expect("invalid fee key");
        assert!(!vk.is_weak(), "invalid fee key");
        key
    }

    pub fn peer_uid(name: &str) -> u32 {
        let uid = setting(name).parse::<u32>().expect("invalid peer uid");
        assert!(
            uid != 0 && uid != own_uid() && uid != u32::MAX,
            "separate peer uid required"
        );
        uid
    }

    // Verify every ancestor before accessing the next. Only root and the named
    // service may modify these paths. The shared socket directory allows traversal.
    pub fn check_parent(path: &Path, owner: u32) {
        assert!(path.is_absolute(), "absolute path required");
        let parent = path.parent().expect("parent required");
        assert_eq!(
            parent.canonicalize().expect("canonical parent").as_os_str(),
            parent.as_os_str()
        );
        for dir in parent.ancestors() {
            let m = fs::symlink_metadata(dir).expect("secure path");
            assert!(
                m.is_dir() && (m.uid() == owner || m.uid() == 0) && m.mode() & 0o022 == 0,
                "unsafe directory"
            );
        }
    }

    pub fn private_file(file: &File, writable: bool) -> bool {
        let m = file.metadata().expect("private file");
        let mode = m.mode() & 0o7777;
        m.is_file()
            && m.uid() == own_uid()
            && m.nlink() == 1
            && (mode == 0o600 || (!writable && mode == 0o400))
    }

    pub fn filesystem(file: &File) -> libc::c_long {
        let mut stat = std::mem::MaybeUninit::<libc::statfs>::uninit();
        // SAFETY: fstatfs initializes stat on success, and the file is held open.
        unsafe {
            assert_eq!(libc::fstatfs(file.as_raw_fd(), stat.as_mut_ptr()), 0);
            stat.assume_init().f_type
        }
    }

    fn decode(bytes: &[u8]) -> Option<Zeroizing<[u8; 32]>> {
        let hex = bytes.strip_suffix(b"\n").unwrap_or(bytes);
        if hex.len() != 64 {
            return None;
        }
        let digit = |n: u8| match n {
            b'0'..=b'9' => Some(n - b'0'),
            b'a'..=b'f' => Some(n - b'a' + 10),
            _ => None,
        };
        let mut secret = Zeroizing::new([0; 32]);
        for (byte, pair) in secret.iter_mut().zip(hex.chunks_exact(2)) {
            *byte = digit(pair[0])? * 16 + digit(pair[1])?;
        }
        if *secret == [0; 32] {
            return None;
        }
        Some(secret)
    }

    pub fn credential(path: &Path) -> Zeroizing<[u8; 32]> {
        check_parent(path, own_uid());
        let file = OpenOptions::new()
            .read(true)
            .custom_flags(libc::O_NOFOLLOW | libc::O_NONBLOCK)
            .open(path)
            .expect("private credential");
        assert!(
            private_file(&file, false) && filesystem(&file) == libc::TMPFS_MAGIC,
            "private tmpfs credential required"
        );
        let mut bytes = Zeroizing::new([0; 66]);
        let mut reader = file.take(66);
        let mut total = 0;
        loop {
            let n = reader.read(&mut bytes[total..]).expect("credential read");
            if n == 0 {
                break;
            }
            total += n;
        }
        decode(&bytes[..total]).expect("invalid credential")
    }

    pub fn master(path: &str) -> [u8; 32] {
        protect();
        assert!(
            std::env::var_os("GHOST_SIGNER_SEED_FILE").is_none(),
            "signing credentials must stay outside the worker"
        );
        let door = fs::canonicalize(setting("GHOST_DOOR_TOKEN_FILE")).expect("door token");
        assert_ne!(
            door,
            Path::new(path),
            "distinct door and master credentials required"
        );
        *credential(Path::new(path))
    }

    pub fn check_identity(viewer: &Wallet) {
        assert_eq!(
            viewer.solana,
            public("GHOST_SERVICE_IDENTITY"),
            "wrong service identity"
        );
        assert_ne!(viewer.solana, payer(), "separate fee key required");
        // Probe the credentialed peer without submitting a message or using a quota slot.
        connect().expect("dedicated signer unavailable");
    }

    pub fn socket(owner: u32) -> PathBuf {
        let path = PathBuf::from(setting("GHOST_SIGNER_SOCKET"));
        check_parent(&path, owner);
        path
    }

    pub fn authenticate(stream: &UnixStream, expected: u32) -> io::Result<()> {
        let mut cred = std::mem::MaybeUninit::<libc::ucred>::uninit();
        let size = std::mem::size_of::<libc::ucred>() as libc::socklen_t;
        let mut len = size;
        // SAFETY: buf and len are valid writable buffers. Only a complete
        // successful SO_PEERCRED result is read.
        unsafe {
            if libc::getsockopt(
                stream.as_raw_fd(),
                libc::SOL_SOCKET,
                libc::SO_PEERCRED,
                cred.as_mut_ptr().cast(),
                &mut len,
            ) != 0
            {
                return Err(io::Error::last_os_error());
            }
            if len != size || cred.assume_init().uid != expected {
                return Err(io::ErrorKind::PermissionDenied.into());
            }
        }
        let timeout = Some(Duration::from_secs(3));
        stream.set_read_timeout(timeout)?;
        stream.set_write_timeout(timeout)
    }

    pub fn header(
        payer: &Pubkey,
        mint: &[u8; 32],
        worker: u32,
        cap: usize,
        until: u64,
    ) -> [u8; 32] {
        Sha256::hashv(&[
            b"ghost fee journal v1",
            &RING,
            payer.as_ref(),
            mint,
            &worker.to_le_bytes(),
            &(cap as u64).to_le_bytes(),
            &until.to_le_bytes(),
        ])
        .unwrap()
    }

    fn check_policy(stream: &mut UnixStream, expected: &[u8; 32]) -> io::Result<()> {
        let mut value = [0; 32];
        stream.read_exact(&mut value)?;
        if &value != expected {
            return Err(io::ErrorKind::PermissionDenied.into());
        }
        Ok(())
    }

    fn connect() -> io::Result<UnixStream> {
        let signer = peer_uid("GHOST_SIGNER_UID");
        let mint = public("GHOST_SIGNER_MINT");
        assert_eq!(mint, public("GHOST_MINT"), "signer mint mismatch");
        let pin = header(
            &payer(),
            &mint.to_bytes(),
            own_uid(),
            setting("GHOST_SIGNER_CAP").parse().expect("signature cap"),
            setting("GHOST_SIGNER_UNTIL").parse().expect("expiry"),
        );
        let mut stream = UnixStream::connect(socket(signer))?;
        authenticate(&stream, signer)?;
        check_policy(&mut stream, &pin)?;
        Ok(stream)
    }

    pub(super) fn attach(payer: &Pubkey, mut message: Vec<u8>, reply: &[u8]) -> Option<Vec<u8>> {
        let vk = VerifyingKey::from_bytes(&payer.to_bytes()).ok()?;
        let signature = Signature::from_slice(reply).ok()?;
        vk.verify_strict(&message, &signature).ok()?;
        message.extend_from_slice(reply);
        Some(message)
    }

    // No unsigned packet goes to the node. The socket receives only the message
    // that would be public on-chain. One request per connection, EOF framed.
    pub fn request(
        ix: &Instruction,
        recent: &[u8; 32],
        market: &Pubkey,
        last: u64,
    ) -> Result<Vec<u8>, String> {
        let payer = payer();
        let message = fee_message(payer, ix, recent);
        let at = std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .map_err(|_| "invalid clock")?
            .as_secs();
        validate(&message, &payer, market, Some(last), at).ok_or("rejected settlement intent")?;
        let mut socket = connect().map_err(|_| "signer unavailable")?;
        let mut reply = Vec::with_capacity(65);
        socket
            .write_all(&message)
            .and_then(|_| socket.shutdown(Shutdown::Write))
            .and_then(|_| socket.take(65).read_to_end(&mut reply))
            .map_err(|_| "signer unavailable")?;
        attach(&payer, message, &reply).ok_or_else(|| "signer refused".into())
    }

    pub fn market_for(mint: &[u8; 32]) -> Pubkey {
        key_of(&Address::find_program_address(&[POOL_SEED, mint], &Address::new_from_array(RING)).0)
    }

    // Rebuild all account privileges with the pinned SDK. The worker knows
    // the expected last slot. The signer instead pins the market independently.
    pub fn validate(
        message: &[u8],
        payer: &Pubkey,
        market: &Pubkey,
        last: Option<u64>,
        at: u64,
    ) -> Option<[u8; 32]> {
        if message.len() > MAX_MESSAGE || *market == *payer {
            return None;
        }
        let mut packet = message.to_vec();
        packet.extend_from_slice(&[0; 64]);
        let (_, actual, _, _, ix) = unsigned(&packet)?;
        let recent: [u8; 32] = message.get(8..40)?.try_into().ok()?;
        if actual != *payer
            || recent == [0; 32]
            || ix.program_id.to_bytes() != RING
            || ix.accounts.iter().filter(|a| a.is_signer).count() != 1
        {
            return None;
        }
        let data = &ix.data;
        let pay = carried(data)?;
        if pay.get(..PROOF_BYTES)? == [0; PROOF_BYTES] {
            return None;
        }
        let wire = pay.get(PROOF_BYTES..)?;
        let tx = TransactIxData::deserialize(wire).ok()?;
        let CircuitId::ConfidentialRingEddsa(n, m, p) = tx.circuit else {
            return None;
        };
        if !(1..=180).contains(&tx.expiry_unix_ts.checked_sub(at)?)
            || tx.proof == TransactProof::zeroed()
            || usize::from(p) != N_PUBLIC_SLOTS as usize
            || tx.inputs.len() != usize::from(n)
            || tx.outputs.iter().any(|o| {
                !matches!(o.owner_tag, OwnerTag::Inline(_))
                    || o.data.as_deref().and_then(|b| b.get(BODY_KEY))
                        != Some(tx.tx_viewing_pk.as_slice())
            })
            || tx.tree_contexts.len() != 1
            || tx.inputs.iter().any(|i| i.tree_index != 0)
            || !tx.interface_transfers.is_empty()
            || !tx.messages.is_empty()
            || tx.data_hash.is_some()
            || tx.ring_data_hash.is_some()
            || tx.serialize().ok()?.as_slice() != wire
        {
            return None;
        }
        let kind = data[0];
        // The SDK omits compact padding. Circuit width and transmitted outputs
        // differ for claims, fills without change, and every refund.
        match (kind, n, m, tx.outputs.len()) {
            (24, 2, 4, 3) | (24, 3, 4, 3 | 4) => {
                let first = n64(&data[34..42]);
                let end = n64(&data[42..50]);
                if data[33] > 1
                    || first == 0
                    || end.checked_sub(first)? > 32
                    || last.is_some_and(|slot| slot != end)
                {
                    return None;
                }
            }
            (25, 1, 2, 1) => {
                let first = n64(&data[33..41]);
                if first == 0
                    || last.is_some_and(|slot| first > slot)
                    || market_for(data[1..33].try_into().ok()?) != *market
                {
                    return None;
                }
            }
            _ => return None,
        }
        let mut accounts = door_accounts(&env(), payer, market, &tx);
        if kind == 24 {
            accounts.insert(0, AccountMeta::new(*market, false));
        }
        let rebuilt = Instruction {
            program_id: env().app,
            accounts,
            data: ix.data,
        };
        if fee_message(*payer, &rebuilt, &recent) != message {
            return None;
        }
        // Exclude the replaceable blockhash, so a new one cannot authorize a replay.
        Sha256::hashv(&[b"ghost fee intent v1", market.as_ref(), &rebuilt.data]).ok()
    }

    #[cfg(test)]
    mod tests {
        use super::*;

        #[test]
        fn strict_secret_and_no_empty_reply() {
            let sample = "ab".repeat(32);
            assert!(decode(sample.as_bytes()).is_some());
            assert!(decode(format!("{sample}\n").as_bytes()).is_some());
            for value in [
                format!("{sample}\n\n"),
                sample.to_uppercase(),
                "0".repeat(64),
                sample[..62].into(),
            ] {
                assert!(decode(value.as_bytes()).is_none());
            }
            let key = Pubkey::new_from_array([1; 32]);
            for n in [0, 63, 64, 65] {
                assert!(attach(&key, vec![1], &vec![0; n]).is_none());
            }
        }

        #[test]
        fn mismatched_or_truncated_policy_cannot_pass_preflight() {
            let (mut client, mut signer) = UnixStream::pair().unwrap();
            let pin = header(&Pubkey::new_from_array([1; 32]), &[2; 32], 500, 7, 100);
            let other = header(&Pubkey::new_from_array([1; 32]), &[2; 32], 500, 8, 100);
            signer.write_all(&pin).unwrap();
            signer.write_all(&other).unwrap();
            signer.write_all(&pin[..31]).unwrap();
            signer.shutdown(Shutdown::Write).unwrap();
            check_policy(&mut client, &pin).unwrap();
            assert!(check_policy(&mut client, &pin).is_err());
            assert!(check_policy(&mut client, &pin).is_err());
        }

        #[test]
        fn peer_identity_is_kernel_supplied() {
            let (a, _b) = UnixStream::pair().unwrap();
            authenticate(&a, own_uid()).unwrap();
            assert!(authenticate(&a, own_uid() ^ 1).is_err());
        }
    }
}
