//! Synthetic application proofs only. See docs/PROOF_CHECKS.md for prerequisites.
#![allow(dead_code, unused_imports)]
#![cfg(unix)]
include!("../src/core.rs");
use std::os::unix::fs::DirBuilderExt;
include!("support/pool.rs");

struct Scratch(PathBuf);
impl Scratch {
    fn new() -> Self {
        let path = std::env::temp_dir()
            .canonicalize()
            .unwrap()
            .join(format!("ghost-application-{}", std::process::id()));
        fs::DirBuilder::new().mode(0o700).create(&path).unwrap();
        Self(path)
    }
}
impl Drop for Scratch {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

struct Case {
    name: &'static str,
    folder: &'static str,
    expected: Vec<u8>,
    json: String,
}

fn cases() -> [Case; 2] {
    let bps: u64 = 300;
    let master = tagged("offline service test", &[&bps.to_le_bytes()]);
    let service = wallet(service_identity(&master));
    let creator = wallet([24; 32]);
    let trader = wallet([25; 32]);
    let platform = wallet([26; 32]);
    let market = market_at(&[27; 32], &service.address, 2);
    let config = config_of(
        &market,
        bps,
        field(&creator.address.owner_hash().unwrap()),
        field(&platform.address.owner_hash().unwrap()),
    );
    let key = market_key();
    let deposit = |asset, amount, index, order: Option<Order>| {
        note(
            &market.address,
            Some(&key),
            asset,
            amount,
            index,
            fe(index + 1),
            order.as_ref(),
        )
    };
    let notes = [
        deposit(market.mint, SUPPLY, 0, None),
        deposit(Mint::SOL, DUST, 1, None),
    ];
    let secrets = Secrets {
        salt: [f(0), f(20)],
        keys: [f(0), f(21)],
        tags: [fe(22), fe(23), fe(24)],
        seed: fe(25),
    };
    let opening = build(
        &open_row(300, [50, 82]),
        config,
        &notes,
        &market,
        &creator.solana,
        &service.keys,
        None,
        &secrets,
        2,
    );
    relation(&opening.app);
    assert_eq!(opening.app.prior, creation_state_hash(config));
    let order = Order {
        side: SIDE_BUY,
        limit: 12_000_000,
        expiry: 100,
        nonce: 17,
        pay: trader.address,
    };
    let spent = deposit(Mint::SOL, 5_000_001, 4, Some(order));
    let refund = refund_of(
        &order,
        &spent,
        &market,
        &trader,
        Some(&trader.key),
        101,
        &creator.solana,
        fe(203),
        5,
    );
    refund_relation(&refund.app);
    [
        Case {
            name: "market",
            folder: "circuit",
            expected: statement(&opening.app),
            json: opening.app.to_json().unwrap(),
        },
        Case {
            name: "refund",
            folder: "refund",
            expected: refund_statement(&refund.app),
            json: refund.app.to_json().unwrap(),
        },
    ]
}

fn verified(case: &Case, work: &Path, wire: &[u8]) -> bool {
    if wire.get(PROOF_BYTES..) != Some(case.expected.as_slice()) {
        return false;
    }
    let proof = work.join("public.bin");
    let statement = work.join("expected.le");
    fs::write(&proof, wire).unwrap();
    fs::write(&statement, &case.expected).unwrap();
    let cli = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../tools/proof-review/verify.mjs");
    let out = std::process::Command::new("node")
        .env_remove("NODE_OPTIONS")
        .arg(cli)
        .args(["seeded", case.name])
        .arg(proof)
        .arg(statement)
        .output()
        .expect("Node is required for application proof checks");
    if !out.status.success() {
        assert!(
            out.stderr.starts_with(b"Proof review failed."),
            "reviewer unavailable"
        );
        return false;
    }
    let receipt: serde_json::Value = serde_json::from_slice(&out.stdout).unwrap();
    receipt["profile"] == "seeded"
        && receipt["relation"] == case.name
        && receipt["proofVerified"] == true
        && receipt["proofWireSha256"] == hex(&digest_of(wire))
}

#[test]
#[ignore = "requires Node and the launchpad lockfile"]
fn invalid_application_proofs() {
    let work = Scratch::new();
    for case in cases() {
        let mut wire = vec![0; PROOF_BYTES];
        wire.extend_from_slice(&case.expected);
        assert!(!verified(&case, &work.0, &wire));
        wire.pop();
        assert!(!verified(&case, &work.0, &wire));
        assert!(
            application_proof(
                &work.0.join("missing-xark"),
                &work.0,
                &work.0,
                case.name,
                &case.json,
                "ghost-negative",
                case.expected.len() / 32
            )
            .is_err()
        );
        assert!(!work.0.join(format!("{}.json", case.name)).exists());
    }
}

#[test]
#[ignore = "requires seeded circuit builds and an independently trusted Xark digest"]
fn seeded_application_proofs() {
    prove_cases(cases());
}

#[test]
#[ignore = "requires both the synthetic Xark candidate and the pinned loopback SPR prover"]
fn joint_settlement_proofs() {
    let mut applications = Vec::new();
    market_flow(|expected, json| {
        applications.push(Case {
            name: "market",
            folder: "circuit",
            expected,
            json,
        });
    });
    assert_eq!(applications.len(), 5);
    refund_flow(|expected, json| {
        applications.push(Case {
            name: "refund",
            folder: "refund",
            expected,
            json,
        });
    });
    assert_eq!(applications.len(), 6);
    prove_cases(applications);
}

fn prove_cases(inputs: impl IntoIterator<Item = Case>) {
    let root =
        PathBuf::from(std::env::var_os("GHOST_TEST_CANDIDATE").expect("set GHOST_TEST_CANDIDATE"));
    assert!(
        root.is_absolute() && root.join("DO_NOT_DEPLOY.txt").is_file(),
        "expected a test candidate"
    );
    let xark = root.join("tools/xark");
    let trusted = std::env::var("GHOST_TEST_XARK_SHA256").expect("set GHOST_TEST_XARK_SHA256");
    assert_eq!(
        hex(&digest_of(&fs::read(&xark).expect("missing Xark"))),
        trusted,
        "wrong Xark"
    );
    let work = Scratch::new();
    for case in inputs {
        let build = root.join(case.folder);
        let target = build.join("target/xark/ghost-amm-note-binding");
        for file in ["circuit.xbc", "vk.bin", "pk.bin"] {
            assert!(target.join(file).is_file(), "missing {} {file}", case.name);
        }
        let name = case.name;
        let wire = application_proof(
            &xark,
            &build,
            &work.0,
            name,
            &case.json,
            &format!("ghost-{name}-verifier"),
            case.expected.len() / 32,
        )
        .unwrap_or_else(|_| panic!("Xark failed to prove or export {name}"));
        let key = fs::read(
            work.0
                .join(format!("{name}.export/verifying_key.solana.bin")),
        )
        .unwrap();
        let pinned = Path::new(env!("CARGO_MANIFEST_DIR"))
            .join("../verifier")
            .join(format!("{name}.verifying_key.solana.bin"));
        assert!(
            key == fs::read(pinned).unwrap(),
            "wrong seeded verification key for {name}"
        );
        assert!(verified(&case, &work.0, &wire), "invalid {name} proof");
        let mut changed = wire;
        changed[0] ^= 1;
        assert!(!verified(&case, &work.0, &changed));
        println!("{name}: seeded proof verified, modified proof rejected");
    }
}
