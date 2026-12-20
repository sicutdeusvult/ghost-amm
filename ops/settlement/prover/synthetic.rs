// An isolated test of the worker's signed v1 transport and proof verifier.
// The upstream Go fixtures use the public test ring field 90. They never
// enter Hosted::select, a production worker, a signer or a transaction.
use super::super::{
    CIRCUITS, Hosted, authenticate,
    tests::{VECTORS, statement},
};
use super::*;
use spr_client::{
    ClientError, Prover, ProverClient,
    prover::{Delivery, ExpectedProvingKey, ProofCompressed, ProveRequest},
};
use std::io::Read;
use std::os::unix::fs::{MetadataExt, OpenOptionsExt};
use std::path::PathBuf;
use std::time::Instant;
use zeroize::Zeroizing;

// Same exact Go-encoded requests as interop/proofs/hosted.mjs, CIRCUITS order.
const REQUESTS: [&str; 4] = [
    "265b455c692ec960e3ca1944957fe15208964db8113c29d628a96f930c1f7897",
    "40ed8d69e1b600fbed798c138c25d3e39f2f96bfd7104e8175b6490a537f0ec5",
    "0269f88013b309d7633d115016b255f7da1f769a5721c6ec20c8b493ec37eabd",
    "1dc2eecd84e72ccd8ff277b64aac8fefdb71a85009722acfb7a7c3743ca14e4e",
];
const MAX_REQUEST: u64 = 32 * 1024;

struct Fixture {
    pin: &'static Circuit,
    json: Zeroizing<String>,
    hash: [u8; 32],
}

impl ProveRequest for Fixture {
    fn body(&self) -> Result<Zeroizing<String>, ClientError> {
        Ok(self.json.clone())
    }

    fn proving_key(&self) -> Result<ExpectedProvingKey, ClientError> {
        Ok(ExpectedProvingKey {
            name: self.pin.name.to_owned(),
            sha256: statement(self.pin.sha256),
        })
    }

    fn delivery(&self) -> Delivery {
        Delivery::InResponse
    }
}

fn read_all() -> Checked<Vec<Fixture>> {
    Hosted::new()?;
    let root = PathBuf::from(
        std::env::var_os("GHOST_SYNTHETIC_INPUTS").ok_or("missing fixture directory")?,
    );
    if !root.is_absolute() || root.canonicalize().ok().as_ref() != Some(&root) || !root.is_dir() {
        return Err("invalid fixture directory");
    }
    let mut fixtures = Vec::new();
    for (i, pin) in CIRCUITS.iter().enumerate() {
        let file = std::fs::OpenOptions::new()
            .read(true)
            .custom_flags(libc::O_NONBLOCK | libc::O_NOFOLLOW)
            .open(root.join(format!("{}.request", pin.name)))
            .map_err(|_| "missing synthetic request")?;
        let meta = file.metadata().map_err(|_| "fixture metadata")?;
        if !meta.is_file() || meta.nlink() != 1 || !(1..=MAX_REQUEST).contains(&meta.len()) {
            return Err("invalid fixture file");
        }
        let mut json = Zeroizing::new(String::new());
        file.take(MAX_REQUEST + 1)
            .read_to_string(&mut json)
            .map_err(|_| "fixture read")?;
        if json.len() as u64 != meta.len()
            || hex(&Sha256::hash(json.as_bytes()).map_err(|_| "digest")?) != REQUESTS[i]
        {
            return Err("synthetic request digest");
        }
        let v: serde_json::Value = serde_json::from_str(&json).map_err(|_| "fixture JSON")?;
        if v["publicInputHash"] != format!("0x{}", VECTORS[i].1)
            || v["ringProgramId"] != format!("0x{:064x}", 90)
            || v["circuitType"]
                != if pin.shape.0 {
                    "transfer-eddsa-ring"
                } else {
                    "transfer-ring"
                }
            || v["nInputs"] != pin.shape.1
            || v["nOutputs"] != pin.shape.2
        {
            return Err("synthetic statement mismatch");
        }
        fixtures.push(Fixture {
            pin,
            json,
            hash: statement(VECTORS[i].1),
        });
    }
    Ok(fixtures)
}

#[derive(Debug)]
struct Archived(usize);

impl BlockingHttpClient for Archived {
    fn send(&self, req: HttpRequest) -> Result<HttpResponse, ApiError> {
        if req.url != format!("http://127.0.0.1{}", CIRCUITS[self.0].route())
            || req.method != Method::POST
            || header(&req.headers, "x-sync") != "true"
            || hex(&Sha256::hash(&req.body).map_err(|_| refused())?) != REQUESTS[self.0]
        {
            return Err(refused());
        }
        Ok(HttpResponse {
            status: StatusCode::OK,
            headers: Default::default(),
            body: VECTORS[self.0].0.as_bytes().to_vec(),
        })
    }
}

// Keep only the permit and dispatch stages, HTTP status, wire version
// match and fixed diagnostic codes. Never emit response text or headers.
fn category(response: &HttpResponse) -> &'static str {
    if response.status == StatusCode::OK {
        return "ok";
    }
    if header(&response.headers, "spr-tee") == "v1" {
        return "encrypted_refusal";
    }
    let Ok(data) = serde_json::from_slice::<serde_json::Value>(&response.body) else {
        return "non_json";
    };
    let error = &data["error"];
    match (error["code"].as_str(), error["message"].as_str()) {
        (Some("PROOF_TICKET"), Some("A fresh proof permit and ciphertext are required.")) => {
            "upload_admission"
        }
        (
            Some("PROOF_TICKET"),
            Some("A fresh permit and an encrypted proof request are required."),
        ) => "body_admission",
        (Some("PROOF_TICKET"), Some("Invalid or expired proof permit.")) => "dispatch_admission",
        (Some("PROOF_TICKET"), _) => "permit_refusal",
        (Some("SPR_BODY"), _) => "missing_or_unreadable_body",
        (Some("PROOF_BUDGET" | "PROOF_LIMIT" | "PROVIDER_LIMIT" | "RATE_LIMITED"), _) => "capacity",
        _ => "other",
    }
}

#[derive(Debug)]
struct Trace(Client);

impl BlockingHttpClient for Trace {
    fn send(&self, req: HttpRequest) -> Result<HttpResponse, ApiError> {
        if req.method != Method::POST {
            return self.0.send(req);
        }
        let stage = if req.url == TICKET {
            "permit"
        } else {
            "dispatch"
        };
        println!("GHOST_RUST_HTTP {stage} attempting");
        let reply = self.0.send(req);
        match &reply {
            Ok(r) => println!(
                "GHOST_RUST_HTTP {stage} status={} v1={} result={}",
                r.status.as_u16(),
                header(&r.headers, "spr-tee") == "v1",
                category(r)
            ),
            Err(_) => println!("GHOST_RUST_HTTP {stage} transport_incomplete"),
        }
        reply
    }
}

fn verify(client: ProverClient, fixture: &Fixture) -> Checked<String> {
    let proof = client.prove(fixture).map_err(|err| match err {
        ClientError::Tee(_) => "encrypted response failed",
        ClientError::ProvingKeyMismatch { .. } | ClientError::MissingProvingKeySha256 { .. } => {
            "proof key mismatch"
        }
        ClientError::ProofParse(_) => "invalid proof response",
        ClientError::ProverRejected { .. } => "prover rejected request",
        _ => "proof request failed",
    })?;
    fixture.pin.verify(proof, fixture.hash)?;
    let mut wrong = fixture.hash;
    wrong[31] ^= 1;
    if fixture.pin.verify(proof, wrong).is_ok() {
        return Err("statement mismatch accepted");
    }
    let compressed = ProofCompressed::try_from(proof).map_err(|_| "proof compression")?;
    if fixture.pin.shape.0 {
        compressed
            .into_committed_transact_parts()
            .map_err(|_| "missing commitment")?;
    } else {
        compressed.to_transact_proof();
    }
    let mut fields: Vec<&[u8]> = vec![&proof.a, &proof.b, &proof.c];
    if let Some(extra) = &proof.commitment {
        fields.push(&extra.commitment);
        fields.push(&extra.commitment_pok);
    }
    Ok(hex(&Sha256::hashv(&fields).map_err(|_| "proof digest")?))
}

// Replay every route in memory before constructing any network client.
fn validated() -> Checked<Vec<Fixture>> {
    let fixtures = read_all()?;
    for (i, fixture) in fixtures.iter().enumerate() {
        verify(
            ProverClient::with_client("http://127.0.0.1".into(), Archived(i)),
            fixture,
        )?;
    }
    Ok(fixtures)
}

#[test]
#[ignore = "offline replay with the four synthetic Go requests"]
fn replay_four() -> Checked<()> {
    validated().map(drop)
}

#[test]
#[ignore = "opt-in, one encrypted request per pinned public fixture"]
fn submit_four() -> Checked<()> {
    if std::env::var("GHOST_SYNTHETIC_SUBMIT").as_deref() != Ok("helius-v1-four") {
        return Err("explicit opt-in required");
    }
    let fixtures = validated()?;
    for fixture in &fixtures {
        let start = Instant::now();
        let client = authenticate(Relay::new(Trace(test_client()?), Some(fixture.pin)))?;
        let attestation_and_catalog_ms = start.elapsed().as_millis();
        println!("Starting synthetic request {}. No retry.", fixture.pin.name);
        let digest = verify(client, fixture)?;
        println!(
            "GHOST_RUST_V1 {}",
            serde_json::json!({
                "synthetic": true, "release": "BLOCKED", "route": fixture.pin.route(),
                "key_sha256": fixture.pin.sha256, "public_input_hash": hex(&fixture.hash),
                "sdk_proof_sha256": digest, "verified": true, "alternate_rejected": true,
                "attestation_and_catalog_ms": attestation_and_catalog_ms,
                "elapsed_ms": start.elapsed().as_millis()
            })
        );
    }
    Ok(())
}
