//! Public fixtures only. The field elements come from Ghost's synthetic inputs.
//! The Go report separately hashes the serialized statements with SHA-256.
use serde_json::Value;
use spr_client::prover::{known_proving_keys, verify_proof_statement, Proof};
use spr_interface::verifying_keys as vk;

fn bytes(s: &str) -> [u8; 32] {
    assert_eq!(s.len(), 64);
    std::array::from_fn(|i| u8::from_str_radix(&s[2 * i..2 * i + 2], 16).unwrap())
}

macro_rules! check_ring {
    ($module:ident, $statement:literal, $anonymous:literal) => {
        #[test]
        fn $module() {
            use vk::$module as circuit;
            let name = concat!(stringify!($module), ".key");
            let body = include_str!(concat!("ghost/current/", stringify!($module), ".key.json"));
            let previous = include_str!(concat!("ghost/previous/", stringify!($module), ".key.json"));
            let manifest: Value = serde_json::from_str(include_str!("ghost/spp-v11.json")).unwrap();
            let reply: Value = serde_json::from_str(body).unwrap();
            let old_reply: Value = serde_json::from_str(previous).unwrap();
            let current = &manifest["keys"][name];
            let old = &manifest["previous_keys"][name];
            assert_ne!(old, current);
            assert_eq!(&reply["provingKeySha256"], current);
            assert_eq!(&old_reply["provingKeySha256"], old);
            let pin = bytes(current.as_str().unwrap());
            assert_eq!(pin, circuit::VERIFYINGKEY_PROVING_KEY_SHA256);
            assert!(!circuit::VERIFYINGKEY_INSECURE_TEST_SETUP);
            assert_eq!(
                known_proving_keys().filter(|(k, _)| *k == name).collect::<Vec<_>>(),
                vec![(name, pin)]
            );
            let field = bytes($statement);
            let proof = Proof::from_gnark_json(body).unwrap();
            assert_eq!(proof.commitment.is_some(), $anonymous);
            assert!(proof.attestation.is_none());
            verify_proof_statement(&proof, field, &circuit::VERIFYINGKEY).unwrap();
            let mut changed = field;
            changed[31] ^= 1;
            assert!(verify_proof_statement(&proof, changed, &circuit::VERIFYINGKEY).is_err());
            let stale = Proof::from_gnark_json(previous).unwrap();
            assert!(verify_proof_statement(&stale, field, &circuit::VERIFYINGKEY).is_err());
        }
    };
}

check_ring!(
    transfer_ring_1_2,
    "2320662496e10671da04b0faa9b9967d9d6ad6b06350ae224047acbd2687d03e",
    false
);

check_ring!(
    transfer_ring_2_4,
    "1a8e5fd77b43acf1ea1ba5bf1677661f91f7d27c80f529df1be5340bbed9e257",
    false
);

check_ring!(
    transfer_ring_3_4,
    "19fcc8f6eb228021f25949f8291d3fdfa6506c91a70a6569ca5ce17f30dc96d8",
    false
);

check_ring!(
    transfer_eddsa_ring_1_2,
    "02fe977c0741561fbd11b2fe8fa7bb73c9385a127c3b88115d203f0bf290d5a5",
    true
);
