//! Offline, single-market fee authorization. No network client or broadcast path.
#![allow(dead_code, unused_imports)]
include!("../core.rs");
include!("../custody.rs");

use ed25519_dalek::SigningKey;
use std::{
    fs::{File, OpenOptions},
    io::{self, Read, Write},
    os::unix::{
        fs::{MetadataExt, OpenOptionsExt},
        net::{UnixListener, UnixStream},
    },
    time::{SystemTime, UNIX_EPOCH},
};

struct Policy {
    payer: Pubkey,
    mint: [u8; 32],
    worker_uid: u32,
    cap: usize,
    until: u64,
}

fn now() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .expect("system clock")
        .as_secs()
}

impl Policy {
    fn load() -> Self {
        let policy = Self {
            payer: custody::payer(),
            mint: custody::public("GHOST_SIGNER_MINT").to_bytes(),
            worker_uid: custody::peer_uid("GHOST_WORKER_UID"),
            cap: custody::setting("GHOST_SIGNER_CAP")
                .parse()
                .expect("signature cap"),
            until: custody::setting("GHOST_SIGNER_UNTIL")
                .parse()
                .expect("expiry"),
        };
        assert!((1..=10_000).contains(&policy.cap), "invalid signature cap");
        assert!(policy.until > now(), "expired authorization");
        assert_ne!(policy.payer.to_bytes(), policy.mint);
        policy
    }

    fn header(&self) -> [u8; 32] {
        custody::header(
            &self.payer,
            &self.mint,
            self.worker_uid,
            self.cap,
            self.until,
        )
    }

    fn intent(&self, message: &[u8], at: u64) -> Option<[u8; 32]> {
        if at >= self.until {
            return None;
        }
        let market = custody::market_for(&self.mint);
        // Reject malformed SDK data even if a library asserts.
        std::panic::catch_unwind(|| custody::validate(message, &self.payer, &market, None, at))
            .ok()
            .flatten()
    }
}

// One durable reservation per authorization. No automatic creation, repair,
// truncation or retry. Before signing, any partial write or sync failure is fatal.
struct Journal {
    file: File,
    previous: [u8; 32],
    intents: HashSet<[u8; 32]>,
    cap: usize,
}

impl Journal {
    fn open(policy: &Policy, initialize: bool) -> Self {
        let path = PathBuf::from(custody::setting("GHOST_SIGNER_JOURNAL"));
        custody::check_parent(&path, custody::own_uid());
        let parent = File::open(path.parent().unwrap()).expect("journal parent");
        let meta = parent.metadata().unwrap();
        assert!(
            meta.uid() == custody::own_uid() && meta.mode() & 0o7777 == 0o700,
            "signer-private journal directory required"
        );
        let fs = custody::filesystem(&parent);
        assert!(
            fs == libc::EXT4_SUPER_MAGIC as libc::c_long
                || fs == libc::XFS_SUPER_MAGIC as libc::c_long,
            "journal requires persistent ext4 or XFS"
        );
        let mut file = OpenOptions::new()
            .read(true)
            .append(true)
            .create_new(initialize)
            .mode(0o600)
            .custom_flags(libc::O_NOFOLLOW | libc::O_NONBLOCK)
            .open(&path)
            .expect("existing journal required for service");
        assert!(
            custody::private_file(&file, true) && file.metadata().unwrap().dev() == meta.dev(),
            "invalid journal"
        );
        file.try_lock().expect("journal already in use");
        if initialize {
            file.write_all(&policy.header())
                .expect("journal initialization");
            file.sync_all().expect("journal sync");
            parent.sync_all().expect("journal directory sync");
            file.rewind().unwrap();
        }
        Self::recover(file, policy).expect("journal corrupt or policy mismatch")
    }

    fn recover(mut file: File, policy: &Policy) -> Option<Self> {
        let mut previous = policy.header();
        let size = usize::try_from(file.metadata().ok()?.len()).ok()?;
        let body = size.checked_sub(32)?;
        if body % 64 != 0 || body / 64 > policy.cap {
            return None;
        }
        let mut header = [0; 32];
        file.read_exact(&mut header).ok()?;
        if header != previous {
            return None;
        }
        let mut intents = HashSet::new();
        for _ in 0..body / 64 {
            let mut intent = [0; 32];
            let mut digest = [0; 32];
            file.read_exact(&mut intent).ok()?;
            file.read_exact(&mut digest).ok()?;
            if !intents.insert(intent) || Sha256::hashv(&[&previous, &intent]).ok()? != digest {
                return None;
            }
            previous = digest;
        }
        Some(Self {
            file,
            previous,
            intents,
            cap: policy.cap,
        })
    }

    fn reserve(&mut self, intent: [u8; 32]) -> bool {
        if self.intents.len() >= self.cap || !self.intents.insert(intent) {
            return false;
        }
        let digest = Sha256::hashv(&[&self.previous, &intent]).unwrap();
        self.file.write_all(&intent).expect("reservation failed");
        self.file.write_all(&digest).expect("reservation failed");
        self.file.sync_all().expect("reservation not durable");
        self.previous = digest;
        true
    }
}

use std::io::Seek as _;

fn process(
    mut stream: UnixStream,
    policy: &Policy,
    journal: &mut Journal,
    key: &SigningKey,
) -> io::Result<()> {
    custody::authenticate(&stream, policy.worker_uid)?;
    if now() >= policy.until || journal.intents.len() >= policy.cap {
        return Err(io::ErrorKind::PermissionDenied.into());
    }
    stream.write_all(&policy.header())?;
    let mut message = Vec::with_capacity(custody::MAX_MESSAGE + 1);
    (&mut stream)
        .take(custody::MAX_MESSAGE as u64 + 1)
        .read_to_end(&mut message)?;
    if let Some(intent) = policy.intent(&message, now()) {
        if journal.reserve(intent) && now() < policy.until {
            let signature = ed25519_dalek::Signer::sign(key, &message);
            stream.write_all(&signature.to_bytes())?;
        }
    }
    Ok(())
}

fn main() {
    // Never log a submitted packet, SDK parse failure, or credential.
    std::panic::set_hook(Box::new(|_| {
        eprintln!("fee signer stopped; check custody configuration and journal")
    }));
    custody::protect();
    let policy = Policy::load();
    let args: Vec<_> = std::env::args().skip(1).collect();
    match args.as_slice() {
        [op] if op == "--initialize" => {
            Journal::open(&policy, true);
            return;
        }
        [op] if op == "--serve" => {}
        _ => panic!("expected --initialize or --serve"),
    }
    let mut journal = Journal::open(&policy, false);
    let path = Path::new("/run/ghost-signer-secrets/seed");
    let key = SigningKey::from_bytes(&custody::credential(path));
    assert_eq!(key.verifying_key().to_bytes(), policy.payer.to_bytes());
    let socket = custody::socket(custody::own_uid());
    let parent = fs::metadata(socket.parent().unwrap()).unwrap();
    assert!(parent.uid() == custody::own_uid() && parent.mode() & 0o7777 == 0o2750);
    // SAFETY: this is a single-threaded service. Newly bound socket mode is 0660.
    unsafe {
        libc::umask(0o117);
    }
    let listener = UnixListener::bind(&socket).expect("secure Unix socket");
    for incoming in listener.incoming() {
        let stream = incoming.expect("signer socket");
        // A dropped connection never causes a retry or releases a reservation.
        let _ = process(stream, &policy, &mut journal, &key);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use spr_interface::instruction::instruction_data::transact::{
        InputUtxo, TransactOutput, TreeContext,
    };

    fn policy() -> Policy {
        Policy {
            payer: Pubkey::new_from_array([41; 32]),
            mint: [42; 32],
            worker_uid: 1234,
            cap: 2,
            until: 2_000_000_000,
        }
    }

    // Only public synthetic parameters, dummy ciphertexts and inert proofs.
    fn tx(n: u8, m: u8) -> TransactIxData {
        TransactIxData {
            expiry_unix_ts: 181,
            tx_viewing_pk: [2; 33],
            salt: [3; 16],
            interface_transfers: vec![],
            data_hash: None,
            ring_data_hash: None,
            outputs: (0..match n {
                1 => 1,
                2 => 3,
                _ => m,
            })
                .map(|i| TransactOutput {
                    utxo_hash: [10 + i; 32],
                    owner_tag: OwnerTag::Inline([1; 32]),
                    data: Some(vec![2; 100]),
                })
                .collect(),
            messages: vec![],
            private_tx_hash: [6; 32],
            circuit: CircuitId::ConfidentialRingEddsa(n, m, N_PUBLIC_SLOTS as u8),
            proof: TransactProof {
                a: [1; 32],
                b: [2; 128],
                c: [3; 32],
            },
            inputs: (0..n)
                .map(|i| InputUtxo {
                    nullifier_hash: [1 + i; 32],
                    tree_index: 0,
                })
                .collect(),
            tree_contexts: vec![TreeContext {
                utxo_tree_root_index: 0,
                nullifier_tree_root_index: 1,
            }],
        }
    }

    fn instruction(p: &Policy, kind: u8, data: &TransactIxData) -> Instruction {
        let market = custody::market_for(&p.mint);
        let accounts = door_accounts(&env(), &p.payer, &market, data);
        let pay = payload(&[1; PROOF_BYTES], &data.serialize().unwrap());
        if kind == 25 {
            refund_door_with(&env(), &p.payer, &p.mint, 100, &[1; 32], &pay, &accounts)
        } else {
            let mut fresh = [1; FRESH];
            fresh[33..41].copy_from_slice(&100u64.to_le_bytes());
            fresh[41..49].copy_from_slice(&132u64.to_le_bytes());
            market_door_with(&env(), &market, &p.payer, &fresh, &pay, &accounts)
        }
    }

    fn encode(p: &Policy, ix: &Instruction) -> Vec<u8> {
        fee_message(p.payer, ix, &[21; 32])
    }

    #[test]
    fn accept_only_canonical_v1_worker_packets() {
        let p = policy();
        for (kind, n, m, real) in [(24, 3, 4, 4), (24, 3, 4, 3), (24, 2, 4, 3), (25, 1, 2, 1)] {
            let mut data = tx(n, m);
            data.outputs.truncate(real);
            let ix = instruction(&p, kind, &data);
            let message = encode(&p, &ix);
            let market = custody::market_for(&p.mint);
            let intent = p.intent(&message, 1).unwrap();
            assert_eq!(
                custody::validate(&message, &p.payer, &market, Some(132), 1),
                Some(intent)
            );
            assert!(custody::validate(&message, &p.payer, &market, Some(99), 1).is_none());
            assert!(p.intent(&message, p.until).is_none());
            assert!(p.intent(&message, 181).is_none());
            assert!(p.intent(&message, 0).is_none());
            assert_eq!(&message[..3], &[0x81, 1, 0]);
            assert_eq!(&message[42..74], p.payer.as_ref());
            assert_eq!(
                p.intent(&fee_message(p.payer, &ix, &[22; 32]), 1),
                Some(intent)
            );
            assert!(p.intent(&fee_message(p.payer, &ix, &[0; 32]), 1).is_none());

            let budget = 42 + usize::from(message[41]) * 32;
            for at in [
                0,
                1,
                2,
                3,
                4,
                40,
                41,
                42,
                budget,
                budget + 8,
                budget + 12,
                budget + 16,
            ] {
                let mut bad = message.clone();
                bad[at] ^= 1;
                assert!(p.intent(&bad, 1).is_none(), "accepted changed offset {at}");
            }
            let mut wrong = policy();
            wrong.mint[0] ^= 1;
            assert!(wrong.intent(&message, 1).is_none());
            for n in [0, 8, 41, 42, budget, message.len() - 1] {
                assert!(p.intent(&message[..n], 1).is_none());
            }
            assert!(p.intent(&[&message[..], &[0; 64]].concat(), 1).is_none());
            assert!(p.intent(&vec![0; custody::MAX_MESSAGE + 1], 1).is_none());
        }
    }

    #[test]
    fn reject_other_programs_transfers_accounts_and_proof_shapes() {
        let p = policy();
        let data = tx(3, 4);
        let ix = instruction(&p, 24, &data);
        let rejects = |bad: &Instruction| assert!(p.intent(&encode(&p, bad), 1).is_none());
        let mut bad = ix.clone();
        bad.program_id = Pubkey::default();
        rejects(&bad);
        let mut bad = ix.clone();
        bad.accounts.push(AccountMeta::new(p.payer, true));
        rejects(&bad);
        let mut bad = ix.clone();
        bad.accounts[2].pubkey = Pubkey::new_from_array([7; 32]);
        rejects(&bad);
        for at in [0, 33, 42] {
            let mut bad = ix.clone();
            bad.data[at] += 1;
            rejects(&bad);
        }
        let mut bad = ix.clone();
        bad.data.push(0);
        rejects(&bad);
        let mut bad = instruction(&p, 25, &tx(1, 2));
        bad.data[1] ^= 1;
        rejects(&bad);
        for (kind, n, m) in [(24, 1, 2), (25, 3, 4), (24, 3, 3)] {
            rejects(&instruction(&p, kind, &tx(n, m)));
        }
        let rejects_tx = |altered: TransactIxData| {
            let mut bad = ix.clone();
            bad.data.truncate(1 + FRESH + PROOF_BYTES);
            bad.data.extend_from_slice(&altered.serialize().unwrap());
            rejects(&bad);
        };
        for (kind, n, m) in [(24, 2, 4), (25, 1, 2)] {
            let mut padded = tx(n, m);
            padded.outputs.push(padded.outputs[0].clone());
            rejects(&instruction(&p, kind, &padded));
        }
        let mut altered = data.clone();
        altered.outputs[0].data = None;
        rejects_tx(altered);
        let mut altered = data.clone();
        altered.inputs[0].tree_index = 1;
        rejects_tx(altered);
        let mut altered = data.clone();
        altered.proof = TransactProof::zeroed();
        rejects_tx(altered);
        let mut altered = data.clone();
        altered.data_hash = Some([5; 32]);
        rejects_tx(altered);
        let mut altered = data;
        altered
            .interface_transfers
            .push(InterfaceTransfer::SolDeposit { amount: 1 });
        rejects_tx(altered);
    }

    #[test]
    fn reservations_survive_restart_and_reject_damage() {
        let p = policy();
        let path =
            std::env::temp_dir().join(format!("ghost-fee-journal-test-{}", std::process::id()));
        let mut f = OpenOptions::new()
            .append(true)
            .create_new(true)
            .read(true)
            .mode(0o600)
            .open(&path)
            .unwrap();
        assert!(custody::private_file(&f, true));
        f.write_all(&p.header()).unwrap();
        f.rewind().unwrap();
        let mut journal = Journal::recover(f, &p).unwrap();
        assert!(journal.reserve([1; 32]));
        drop(journal);
        let open = || {
            OpenOptions::new()
                .append(true)
                .read(true)
                .open(&path)
                .unwrap()
        };
        let mut journal = Journal::recover(open(), &p).unwrap();
        assert!(!journal.reserve([1; 32]));
        assert!(journal.reserve([2; 32]));
        assert!(!journal.reserve([3; 32]));
        drop(journal);
        let mut wrong = policy();
        wrong.cap += 1;
        assert!(Journal::recover(open(), &wrong).is_none());
        let original = fs::read(&path).unwrap();
        for n in [0, 31, 33, original.len() - 1] {
            fs::write(&path, &original[..n]).unwrap();
            assert!(Journal::recover(open(), &p).is_none());
        }
        let mut corrupt = original;
        corrupt[70] ^= 1;
        fs::write(&path, &corrupt).unwrap();
        assert!(Journal::recover(open(), &p).is_none());
        fs::remove_file(path).unwrap();
    }

    // Inert proof bytes, an invented blockhash and a fresh, unfunded key.
    // Test the real socket protocol and restart accounting with no RPC.
    #[test]
    fn signatures_round_trip_and_repeats_are_refused_after_recovery() {
        let fresh = Keypair::new();
        let key = SigningKey::from_bytes(fresh.secret_bytes());
        let p = Policy {
            payer: fresh.pubkey(),
            worker_uid: custody::own_uid(),
            until: now() + 180,
            cap: 3,
            ..policy()
        };
        let path = std::env::temp_dir().join(format!("ghost-socket-test-{}", fresh.pubkey()));
        let mut file = OpenOptions::new()
            .append(true)
            .create_new(true)
            .read(true)
            .mode(0o600)
            .open(&path)
            .unwrap();
        file.write_all(&p.header()).unwrap();
        file.rewind().unwrap();
        let mut journal = Journal::recover(file, &p).unwrap();

        // Fill with change, fee claim and refund. Reopen after every request.
        for (kind, n, m) in [(24, 3, 4), (24, 2, 4), (25, 1, 2)] {
            let mut data = tx(n, m);
            data.expiry_unix_ts = now() + 60;
            let ix = instruction(&p, kind, &data);
            let message = encode(&p, &ix);
            for duplicate in [false, true] {
                let (mut client, server) = UnixStream::pair().unwrap();
                client.write_all(&message).unwrap();
                client.shutdown(std::net::Shutdown::Write).unwrap();
                let result = process(server, &p, &mut journal, &key);
                if duplicate && journal.intents.len() == p.cap {
                    assert_eq!(result.unwrap_err().kind(), io::ErrorKind::PermissionDenied);
                    break;
                }
                result.unwrap();
                let mut header = [0; 32];
                client.read_exact(&mut header).unwrap();
                assert_eq!(header, p.header());
                let mut reply = vec![];
                client.read_to_end(&mut reply).unwrap();
                if duplicate {
                    assert!(reply.is_empty());
                } else {
                    let bytes = custody::attach(&p.payer, message.clone(), &reply).unwrap();
                    let (_, payer, _, _, parsed) = unsigned(&bytes).unwrap();
                    assert_eq!(payer, p.payer);
                    // Compilation coalesces the writable flag for repeated market
                    // accounts. Compare canonical bytes, including those flags.
                    assert!(encode(&p, &parsed) == message);
                    reply[0] ^= 1;
                    assert!(custody::attach(&p.payer, message.clone(), &reply).is_none());
                }
                drop(journal);
                let file = OpenOptions::new()
                    .append(true)
                    .read(true)
                    .open(&path)
                    .unwrap();
                journal = Journal::recover(file, &p).unwrap();
            }
        }
        assert_eq!(journal.intents.len(), 3);
        assert!(!journal.reserve([54; 32]));
        fs::remove_file(path).unwrap();
    }
}
