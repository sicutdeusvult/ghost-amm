use super::*;
use reqwest::{Method, StatusCode};
use serde_json::{Value, json};
use spr_api::{ApiError, BlockingHttpClient, HttpRequest, HttpResponse};
use spr_client::{
    AnonymousEddsaTransferInputs, TransferInput, TransferOutput,
    prover::{
        ProverKeyStatus, ProvingKeyArtifact,
        transact::anonymous_ring_eddsa::AnonymousEddsaAuthorization,
    },
};

// Public statement hashes of the reproducible synthetic inputs used for
// docs/evidence/2026-12-20-helius-v1. No input files or wallet data required.
pub(super) const VECTORS: [(&str, &str); 4] = [
    (
        include_str!("transfer_ring_1_2.key.json"),
        "2320662496e10671da04b0faa9b9967d9d6ad6b06350ae224047acbd2687d03e",
    ),
    (
        include_str!("transfer_ring_2_4.key.json"),
        "1a8e5fd77b43acf1ea1ba5bf1677661f91f7d27c80f529df1be5340bbed9e257",
    ),
    (
        include_str!("transfer_ring_3_4.key.json"),
        "19fcc8f6eb228021f25949f8291d3fdfa6506c91a70a6569ca5ce17f30dc96d8",
    ),
    (
        include_str!("transfer_eddsa_ring_1_2.key.json"),
        "02fe977c0741561fbd11b2fe8fa7bb73c9385a127c3b88115d203f0bf290d5a5",
    ),
];

pub(super) fn statement(s: &str) -> [u8; 32] {
    std::array::from_fn(|i| u8::from_str_radix(&s[2 * i..2 * i + 2], 16).unwrap())
}

// Shape-only placeholders exercise the SDK's real typed request encoder and
// response parser in memory. Verification below uses the public vector hashes.
fn placeholders(pin: &Circuit, hash: [u8; 32]) -> TransferInputs {
    let zero = BigUint::ZERO;
    TransferInputs {
        inputs: vec![
            TransferInput {
                utxo: Default::default(),
                is_dummy: 1u32.into(),
                state_path_elements: vec![],
                state_path_index: zero.clone(),
                nullifier_low_value: zero.clone(),
                nullifier_next_value: zero.clone(),
                nullifier_low_path_elements: vec![],
                nullifier_low_path_index: zero.clone(),
                tree_slot: zero.clone(),
                nullifier: zero.clone(),
                owner_pk_hash: zero.clone(),
                nullifier_secret: Some(zero.clone()),
            };
            pin.shape.1
        ],
        outputs: vec![
            TransferOutput {
                utxo: Default::default(),
                is_dummy: 1u32.into(),
                hash: zero.clone(),
                owner_pk_hash: zero.clone(),
                nullifier_pk: zero.clone(),
            };
            pin.shape.2
        ],
        tree_slots: Default::default(),
        output_tree_id: zero.clone(),
        blinding_seed: zero.clone(),
        external_data_hash: zero.clone(),
        private_tx_hash: zero.clone(),
        public_assets: Default::default(),
        public_amounts: Default::default(),
        // deployments/mainnet/constants.json stores the field little-endian.
        ring_program_id: BigUint::from_bytes_le(&statement(
            "2569f03f322d8acd0aa8e4cf9df968808a49d96633ce6b82cb80e0ad29661906",
        )),
        signer_pk_hashes: vec![],
        input_flags: zero,
        published_output_owner_pk_hashes: vec![],
        cache: Default::default(),
        public_input_hash: BigUint::from_bytes_be(&hash),
    }
}

#[derive(Debug)]
struct Replay(String, String);

impl BlockingHttpClient for Replay {
    fn send(&self, req: HttpRequest) -> Result<HttpResponse, ApiError> {
        assert_eq!(req.url, format!("http://127.0.0.1{}", self.0));
        assert_eq!(req.method, Method::POST);
        assert_eq!(req.headers["x-sync"], "true");
        Ok(HttpResponse {
            status: StatusCode::OK,
            headers: Default::default(),
            body: self.1.as_bytes().to_vec(),
        })
    }
}

#[test]
fn archived_proofs_match_all_four_keys_and_exact_statements() {
    let hosted = Hosted::new().unwrap();
    for (pin, (json, hash)) in CIRCUITS.iter().zip(VECTORS) {
        let hash = statement(hash);
        let inputs = placeholders(pin, hash);
        let selected = hosted.select(&inputs, hash, pin.shape.0).unwrap();
        let http = Replay(selected.route(), json.into());
        let client = ProverClient::with_client("http://127.0.0.1".into(), http);
        let proof = if pin.shape.0 {
            client.prove(&AnonymousEddsaTransferInputs {
                transfer: inputs,
                authorization: AnonymousEddsaAuthorization {
                    owner_public_key: [0; 32],
                    owner_signature: [0; 64],
                    message_digest: [0; 32],
                    default_owner_pk_hash: [0; 32],
                },
            })
        } else {
            client.prove_transfer_ring(&inputs)
        }
        .unwrap();
        selected.verify(proof, hash).unwrap();
        let mut wrong = hash;
        wrong[31] ^= 1;
        assert!(selected.verify(proof, wrong).is_err());
    }
}

#[test]
fn sdk_rejects_proof_with_wrong_or_missing_key_digest() {
    let pin = &CIRCUITS[0];
    let (json, hash) = VECTORS[0];
    for replacement in [Some(json!("a".repeat(64))), None] {
        let mut value: Value = serde_json::from_str(json).unwrap();
        value.as_object_mut().unwrap().remove("provingKeySha256");
        if let Some(digest) = replacement {
            value["provingKeySha256"] = digest;
        }
        let http = Replay(pin.route(), value.to_string());
        let client = ProverClient::with_client("http://127.0.0.1".into(), http);
        assert!(
            client
                .prove_transfer_ring(&placeholders(pin, statement(hash)))
                .is_err()
        );
    }
}

#[test]
fn reject_wrong_program_statement_and_shape_before_network() {
    let hosted = Hosted::new().unwrap();
    let mut inputs = placeholders(&CIRCUITS[1], [1; 32]);
    assert!(hosted.select(&inputs, [1; 32], false).is_ok());
    assert!(hosted.select(&inputs, [1; 32], true).is_err());
    assert!(hosted.select(&inputs, [2; 32], false).is_err());
    inputs.ring_program_id = BigUint::ZERO;
    assert!(hosted.select(&inputs, [1; 32], false).is_err());
    assert!(session(None).is_err());
    assert!(session(Some(&CIRCUITS[0])).is_err());
}

#[test]
fn require_exactly_one_pinned_gnark_artifact_per_key() {
    let catalog = ProverKeys {
        keys: CIRCUITS
            .iter()
            .map(|pin| ProverKeyStatus {
                name: pin.name.into(),
                artifacts: vec![ProvingKeyArtifact {
                    format: ProvingKeyFormat::Gnark,
                    size: pin.size,
                    sha256: pin.sha256.into(),
                    url: String::new(),
                }],
            })
            .collect(),
    };
    check_catalog(&catalog.check().unwrap()).unwrap();
    for i in 0..4 {
        let mut duplicate = catalog.clone();
        duplicate.keys.push(catalog.keys[i].clone());
        assert!(check_catalog(&duplicate).is_err());
        let mut missing = catalog.clone();
        missing.keys.remove(i);
        assert!(check_catalog(&missing).is_err());
        let mut wrong = catalog.clone();
        wrong.keys[i].artifacts[0].size += 1;
        assert!(check_catalog(&wrong).is_err());
        let mut ambiguous = catalog.clone();
        ambiguous.keys[i]
            .artifacts
            .push(catalog.keys[i].artifacts[0].clone());
        assert!(check_catalog(&ambiguous).is_err());
        let mut wrong = catalog.clone();
        wrong.keys[i].artifacts[0].sha256 = "f".repeat(64);
        assert!(check_catalog(&wrong).is_err());
    }
}

#[test]
fn pool_proof_expires_in_three_minutes() {
    let now = || {
        SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_secs()
    };
    let start = now();
    let end = expiry();
    assert!((start + 180..=now() + 180).contains(&end));
}

#[test]
#[ignore = "opt-in public GETs to the signed policy and v1 metadata relay"]
fn live_preflight() {
    Hosted::new().unwrap();
    transport::probe().unwrap();
}
