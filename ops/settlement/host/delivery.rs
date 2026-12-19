// Single-flight submission for isolated ledgers. No signing material or signed
// transaction is stored. Ambiguous delivery always requires reconciliation.
mod delivery {
    use super::*;
    use std::{
        fs::{File, OpenOptions},
        io::Write,
        os::unix::fs::{MetadataExt, OpenOptionsExt},
    };
    pub fn genesis() -> String {
        let s = std::env::var("GHOST_TEST_GENESIS").expect("isolated ledger required");
        let g = bs58::decode(&s).into_vec().expect("invalid test genesis");
        assert!(
            s != "5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d"
                && g.len() == 32
                && g.iter().any(|b| *b != 0),
            "test ledger required"
        );
        s
    }
    pub fn root() -> PathBuf {
        let dir = PathBuf::from(
            std::env::var_os("GHOST_DELIVERY_DIR").expect("delivery directory required"),
        );
        assert!(
            dir.is_absolute() && dir.canonicalize().ok().as_ref() == Some(&dir),
            "invalid delivery directory"
        );
        let meta = fs::symlink_metadata(&dir).expect("delivery metadata");
        let uid = fs::metadata("/proc/self").expect("process owner").uid();
        assert!(
            meta.is_dir() && meta.uid() == uid && meta.mode() & 0o7777 == 0o700,
            "private delivery directory required"
        );
        let anchor = dir.join("genesis");
        let stamp = fs::symlink_metadata(&anchor).expect("missing ledger identity");
        assert!(
            stamp.is_file()
                && stamp.nlink() == 1
                && stamp.mode() & 0o7777 == 0o600
                && stamp.uid() == uid
                && stamp.len() <= 48
                && fs::read(&anchor).ok().as_deref() == Some(genesis().as_bytes()),
            "unexpected delivery volume"
        );
        dir
    }
    pub fn start(dir: &Path) -> File {
        let lock = File::open(dir).expect("private delivery volume");
        lock.try_lock().expect("another delivery writer");
        assert!(
            !dir.join("pending.json")
                .try_exists()
                .expect("pending status"),
            "reconciliation required"
        );
        lock
    }
    pub struct Pending {
        dir: PathBuf,
        data: Vec<u8>,
        archive: PathBuf,
        pub last: u64,
    }
    impl Pending {
        pub fn reserve(dir: PathBuf, record: &Value, digest: &str, last: u64) -> Self {
            let path = dir.join("pending.json");
            let archive = dir.join(format!("finalized-{digest}.json"));
            assert!(
                !archive.try_exists().expect("delivery history"),
                "previously finalized bytes"
            );
            let data = serde_json::to_vec(record).expect("encode intent");
            let mut f = OpenOptions::new()
                .create_new(true)
                .write(true)
                .mode(0o600)
                .open(&path)
                .expect("delivery blocked");
            f.write_all(&data).expect("write intent");
            f.sync_all().expect("sync intent");
            File::open(&dir)
                .unwrap()
                .sync_all()
                .expect("sync intent directory");
            let ticket = Self {
                dir,
                data,
                archive,
                last,
            };
            ticket.verify();
            ticket
        }
        fn verify(&self) {
            let path = self.dir.join("pending.json");
            let meta = fs::symlink_metadata(&path).expect("pending metadata");
            assert!(
                meta.is_file()
                    && meta.nlink() == 1
                    && meta.mode() & 0o7777 == 0o600
                    && meta.len() == self.data.len() as u64
                    && fs::read(path).ok().as_ref() == Some(&self.data),
                "intent changed, hold for review"
            );
        }
        pub fn complete(&self) {
            self.verify();
            let from = self.dir.join("pending.json");
            let directory = File::open(&self.dir).expect("delivery directory");
            fs::hard_link(&from, &self.archive).expect("archive conflict");
            directory.sync_all().expect("sync archive");
            fs::remove_file(from).expect("pending hold");
            directory.sync_all().expect("sync completion");
        }
    }
    #[cfg(test)]
    mod delivery_tests {
        use super::*;
        #[test]
        fn refund_binds_mint_market_and_expiry() {
            let mint = [21; 32];
            let (market, _) =
                Address::find_program_address(&[POOL_SEED, &mint], &Address::new_from_array(RING));
            let scope = key_of(&market);
            let mut ix = Instruction {
                program_id: Pubkey::new_from_array(RING),
                accounts: vec![AccountMeta::new_readonly(scope, false)],
                data: [&[25][..], &mint[..], &65u64.to_le_bytes()].concat(),
            };
            assert_eq!(refund_start(&ix, &scope, 243), Some(65));
            assert_eq!(refund_start(&ix, &scope, 64), None);
            assert_eq!(refund_start(&ix, &ix.program_id, 243), None);
            ix.data[1] ^= 1;
            assert_eq!(refund_start(&ix, &scope, 243), None);
            ix.data[1] ^= 1;
            ix.accounts[0].pubkey = ix.program_id;
            assert_eq!(refund_start(&ix, &scope, 243), None);
        }
        #[test]
        fn sync_before_send_and_restart_barrier() {
            let dir =
                std::env::temp_dir().join(format!("ghost-test-delivery-{}", std::process::id()));
            fs::create_dir(&dir).unwrap();
            let ticket = Pending::reserve(dir.clone(), &json!({"synthetic":true}), "abc", 102);
            assert!(std::panic::catch_unwind(|| start(&dir)).is_err());
            assert!(std::panic::catch_unwind(|| Pending::reserve(
                dir.clone(),
                &Value::Null,
                "different",
                103
            ))
            .is_err());
            ticket.complete();
            let _guard = start(&dir);
            assert!(std::panic::catch_unwind(|| start(&dir)).is_err());
            assert!(std::panic::catch_unwind(|| Pending::reserve(
                dir.clone(),
                &Value::Null,
                "abc",
                102
            ))
            .is_err());
            let second = Pending::reserve(dir.clone(), &Value::Null, "other", 104);
            fs::write(dir.join("pending.json"), b"torn").unwrap();
            assert!(std::panic::catch_unwind(|| second.complete()).is_err());
            assert!(dir.join("pending.json").exists());
            fs::remove_dir_all(&dir).unwrap();
        }
    }
}
fn durable_validate_start(work: &Path) -> std::fs::File {
    let dir = delivery::root();
    assert!(
        work.is_absolute() && !dir.starts_with(work) && !work.starts_with(&dir),
        "separate state and delivery paths required"
    );
    delivery::start(&dir)
}
fn refund_start(ix: &Instruction, scope: &Pubkey, last: u64) -> Option<u64> {
    let (market, _) = Address::find_program_address(
        &[POOL_SEED, ix.data.get(1..33)?],
        &Address::new_from_array(RING),
    );
    let first = u64::from_le_bytes(ix.data.get(33..41)?.try_into().ok()?);
    (ix.data.first() == Some(&25)
        && ix.program_id.to_bytes() == RING
        && first > 0
        && first <= last
        && key_of(&market) == *scope
        && ix.accounts.last()?.pubkey == *scope)
        .then_some(first)
}
struct Flight {
    wire: String,
    name: String,
    handed: Instant,
    first: u64,
    pending: delivery::Pending,
}
impl Node {
    fn check_ledger(&mut self) -> String {
        let port = self
            .url
            .strip_prefix("http://127.0.0.1:")
            .and_then(|s| s.parse::<u16>().ok())
            .expect("numeric loopback RPC required");
        assert!(port != 0 && self.url == format!("http://127.0.0.1:{port}"));
        let genesis = delivery::genesis();
        assert_eq!(
            self.must("getGenesisHash", json!([])).as_str(),
            Some(genesis.as_str()),
            "foreign ledger"
        );
        genesis
    }
    fn hand_in_guarded(
        &mut self,
        tx: &[u8],
        scope: &Pubkey,
        last: u64,
        height: u64,
    ) -> Result<Flight, String> {
        use base64::Engine as _;
        let genesis = self.check_ledger();
        let (sig, _, _, _, ix) = unsigned(tx).expect("signed worker packet");
        assert!(
            ix.program_id.to_bytes() == RING && last > 0 && height > 0,
            "unexpected program or window"
        );
        let kind = ix.data[0];
        let first = match kind {
            24 => {
                let start = u64::from_le_bytes(ix.data[34..42].try_into().unwrap());
                assert!(
                    ix.data[42..50] == last.to_le_bytes()
                        && start <= last
                        && last - start <= 32
                        && ix.accounts[0].pubkey == *scope,
                    "incorrect market binding"
                );
                start
            }
            25 => refund_start(&ix, scope, last).expect("incorrect refund binding"),
            #[cfg(test)]
            2 => 0, // disposable deposit sender in the public validator control
            _ => panic!("unsupported settlement instruction"),
        };
        let name = bs58::encode(sig).into_string();
        let digest = hex(&Sha256::hashv(&[tx]).unwrap());
        let record = json!({"schema":1,"genesis":genesis,"program":ix.program_id.to_string(),
            "scope":scope.to_string(),"kind":kind,"signature":name,"wire_sha256":digest,
            "blockhash":bs58::encode(&tx[8..40]).into_string(),"last_valid_block_height":height,
            "first_slot":first,"last_slot":last});
        let pending = delivery::Pending::reserve(delivery::root(), &record, &digest, last);
        let wire = base64::engine::general_purpose::STANDARD.encode(tx);
        let answer = self.call(
            "sendTransaction",
            json!([wire,{"encoding":"base64",
                      "preflightCommitment":"confirmed","maxRetries":0}]),
        );
        if !matches!(answer, Ok(ref v) if v.as_str()==Some(name.as_str())) {
            panic!("submission uncertain, reconciliation required");
        }
        Ok(Flight {
            wire,
            name,
            handed: Instant::now(),
            first,
            pending,
        })
    }
    fn look(&mut self, f: &mut Flight) -> Option<Result<u64, String>> {
        let v = self.must("getSignatureStatuses", json!([[f.name]]));
        let s = &v["value"][0];
        if s["confirmationStatus"].as_str() != Some("finalized") {
            assert!(
                f.handed.elapsed() < Duration::from_secs(150),
                "finality timeout, reconciliation required"
            );
            std::thread::sleep(Duration::from_millis(100));
            return None;
        }
        let slot = s["slot"].as_u64().expect("finalized slot");
        assert!(
            s.get("err") == Some(&Value::Null) && f.first <= slot && slot <= f.pending.last,
            "failed or late delivery, hold"
        );
        let t=self.must("getTransaction",json!([f.name,{"commitment":"finalized","encoding":"base64","maxSupportedTransactionVersion":1}]));
        assert!(
            t["slot"].as_u64() == Some(slot)
                && t["meta"].get("err") == Some(&Value::Null)
                && t["transaction"][0].as_str() == Some(f.wire.as_str())
                && t["transaction"][1].as_str() == Some("base64"),
            "finalized bytes or status mismatch"
        );
        f.pending.complete();
        Some(Ok(slot))
    }
}
