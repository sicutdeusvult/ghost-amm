//! Built only in a disposable copy with the deployment's ring ID.
//! Reuse both the independent client fixtures and the synthetic pool flows.
#![allow(dead_code, unused_imports)]
include!("../src/core.rs");
include!("support/pool.rs");
include!("handoff.rs");

struct Case {
    name: &'static str,
    folder: &'static str,
    expected: Vec<u8>,
    json: String,
}

// Rust computes the intended statement and verifies the SPR proof first.
// The witness and the statement stay in the sandbox's private tmpfs.
fn prove_cases(cases: impl IntoIterator<Item = Case>) {
    static NEXT: std::sync::atomic::AtomicUsize = std::sync::atomic::AtomicUsize::new(0);
    for case in cases {
        let n = NEXT.fetch_add(1, std::sync::atomic::Ordering::SeqCst);
        let work =
            PathBuf::from(std::env::var_os("GHOST_SYNTHETIC_TMP").unwrap()).join(n.to_string());
        fs::create_dir(&work).unwrap();
        let (fields, at) = match (case.name, case.folder) {
            ("market", "circuit") => (33, 4),
            ("refund", "refund") => (6, 2),
            _ => panic!("unexpected relation"),
        };
        assert_eq!(case.expected.len(), fields * 32);
        assert_eq!(&case.expected[32 * at..32 * (at + 1)], &le(ring()));
        fs::write(work.join("expected.le"), case.expected).unwrap();
        fs::write(work.join("synthetic.json"), case.json).unwrap();
    }
}

#[test]
#[ignore = "requires an isolated four-key loopback prover"]
fn synthetic_pool() {
    assert_eq!(
        env().app.to_string(),
        "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp"
    );
    let mut cases = Vec::new();
    market_flow(|expected, json| {
        cases.push(Case {
            name: "market",
            folder: "circuit",
            expected,
            json,
        });
    });
    assert_eq!(cases.len(), 5);
    refund_flow(|expected, json| {
        cases.push(Case {
            name: "refund",
            folder: "refund",
            expected,
            json,
        });
    });
    assert_eq!(cases.len(), 6);
    prove_cases(cases);
}
