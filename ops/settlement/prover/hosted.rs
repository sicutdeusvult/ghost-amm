use super::{Address, AnonymousRingEddsaProofResult, BigUint, RING, RingTransferProofResult, hex};
use spr_client::{
    Proof, Prover, ProverClient, ProverExt, TransferInputs,
    prover::{
        ProverKeys, ProvingKeyFormat, known_proving_keys,
        tee::{Platform, SignedTeePolicy, TeeNetwork, VERSION},
        verify_proof_statement,
    },
};
use spr_interface::verifying_keys as vk;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

mod transport {
    include!("transport.rs");
}

const BASE: &str = "https://privacycash.fun/api/helius/v1/spr";
const PCR0: &str = "5d5b9e4c051c99c21c2553419850c36ea2c1889cc406fe5d92f264a2a89b3b65f9cc57df82c47db8d143db74df0cff98";
const PROGRAM: &str = "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp";
type Checked<T> = Result<T, &'static str>;

// The SPR proof commits to this timestamp before the witness is assembled.
// Never reuse the simulated ledger's far-future deadline on a real node.
pub(super) fn expiry() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .expect("system clock")
        .as_secs()
        .checked_add(180)
        .expect("pool proof expiry")
}

struct Circuit {
    name: &'static str,
    shape: (bool, usize, usize), // hidden owner, inputs, outputs
    size: u64,
    sha256: &'static str,
}

const CIRCUITS: [Circuit; 4] = [
    Circuit {
        name: "transfer_ring_1_2.key",
        shape: (false, 1, 2),
        size: 9_278_456,
        sha256: "22437f8f22194cb10bf8938a4c66c634d75f6d2abf4c8ed0b1f4c4e3ba9a09fe",
    },
    Circuit {
        name: "transfer_ring_2_4.key",
        shape: (false, 2, 4),
        size: 17_437_749,
        sha256: "4695b1c2e454fd05c6a50f1deb35bb93df2951caa948a8ce187379d149892b21",
    },
    Circuit {
        name: "transfer_ring_3_4.key",
        shape: (false, 3, 4),
        size: 25_460_471,
        sha256: "f24e44410cb5d321676da222f7c29d3d2f018f89ad8f94fc0ae4a678930574dd",
    },
    Circuit {
        name: "transfer_eddsa_ring_1_2.key",
        shape: (true, 1, 2),
        size: 89_967_710,
        sha256: "be870f661af275e750811807628d07117a6ff353d6dd69695e16940bbea4f016",
    },
];

impl Circuit {
    fn route(&self) -> String {
        format!("/prove/{}", self.name.trim_end_matches(".key"))
    }

    fn verify(&self, proof: Proof, statement: [u8; 32]) -> Checked<Proof> {
        if self.shape.0 != proof.commitment.is_some() {
            return Err("wrong commitment type");
        }
        let key = match self.shape {
            (false, 1, 2) => &vk::transfer_ring_1_2::VERIFYINGKEY,
            (false, 2, 4) => &vk::transfer_ring_2_4::VERIFYINGKEY,
            (false, 3, 4) => &vk::transfer_ring_3_4::VERIFYINGKEY,
            (true, 1, 2) => &vk::transfer_eddsa_ring_1_2::VERIFYINGKEY,
            _ => return Err("unsupported circuit"),
        };
        verify_proof_statement(&proof, statement, key).map_err(|_| "invalid proof statement")?;
        Ok(proof)
    }
}

fn check_catalog(catalog: &ProverKeys) -> Checked<()> {
    for pin in &CIRCUITS {
        let mut rows = catalog
            .keys
            .iter()
            .filter(|row| row.name == pin.name || row.name == pin.name.trim_end_matches(".key"));
        let row = rows.next().ok_or("missing circuit")?;
        if row.name != pin.name || rows.next().is_some() {
            return Err("ambiguous circuit");
        }
        let mut files = row
            .artifacts
            .iter()
            .filter(|f| f.format == ProvingKeyFormat::Gnark);
        let file = files.next().ok_or("missing gnark key")?;
        if files.next().is_some() || file.size != pin.size || file.sha256 != pin.sha256 {
            return Err("gnark key mismatch");
        }
    }
    Ok(())
}

// The SDK authenticates the mainnet policy and its freshness, verifies the
// nonce-bound Nitro document and encrypts the catalog and witness. Reuse
// that verified recipient for one proof only. No re-attestation or fallback.
fn session(circuit: Option<&Circuit>) -> Checked<ProverClient> {
    authenticate(transport::relay(circuit)?)
}

fn authenticate(http: impl spr_api::BlockingHttpClient + 'static) -> Checked<ProverClient> {
    let client = ProverClient::with_client(BASE.into(), http)
        .with_signed_tee(SignedTeePolicy::for_network(TeeNetwork::Mainnet))
        .with_proof_timeout(Duration::from_secs(90));
    let image = client
        .attest()
        .map_err(|_| "signed mainnet attestation failed")?;
    if image.platform != Platform::AwsNitro || hex(&image.image_id) != PCR0 {
        return Err("unreviewed prover image");
    }
    let report = client
        .check_proving_keys()
        .map_err(|_| "authenticated key catalog failed")?;
    check_catalog(&report)?;
    Ok(client)
}

// A preflight session has no route, so the HTTP layer also forbids ticket
// and proof submissions even if the SDK ever changes its call sequence.
pub(super) fn preflight() -> Checked<()> {
    Hosted::new()?;
    session(None).map(drop)
}

pub(super) struct Hosted {
    ring: BigUint,
}

impl Hosted {
    pub(super) fn new() -> Checked<Self> {
        if VERSION != "v1" || bs58::encode(RING).into_string() != PROGRAM {
            return Err("wrong ring or TEE protocol");
        }
        for pin in &CIRCUITS {
            if !known_proving_keys()
                .any(|(name, hash)| name == pin.name && hex(&hash) == pin.sha256)
            {
                return Err("unrecognized SDK key");
            }
        }
        let hash = spr_transaction::utxo::program_id_proof_input_hash(&Some(
            Address::new_from_array(RING),
        ))
        .map_err(|_| "invalid ring")?;
        Ok(Self {
            ring: BigUint::from_bytes_be(&hash),
        })
    }

    fn select(
        &self,
        input: &TransferInputs,
        statement: [u8; 32],
        anonymous: bool,
    ) -> Checked<&'static Circuit> {
        if input.ring_program_id != self.ring
            || input.public_input_hash != BigUint::from_bytes_be(&statement)
        {
            return Err("mismatched ring or statement");
        }
        let shape = (anonymous, input.inputs.len(), input.outputs.len());
        CIRCUITS
            .iter()
            .find(|c| c.shape == shape)
            .ok_or("unsupported circuit")
    }

    pub(super) fn signed(&self, built: &RingTransferProofResult) -> Checked<Proof> {
        let pin = self.select(&built.inputs, built.public_input_hash, false)?;
        // The typed SDK call also checks the returned provingKeySha256.
        let proof = session(Some(pin))?
            .prove_transfer_ring(&built.inputs)
            .map_err(|_| "signed proof request failed")?;
        pin.verify(proof, built.public_input_hash)
    }

    pub(super) fn anonymous(&self, built: &AnonymousRingEddsaProofResult) -> Checked<Proof> {
        if built.default_owner_tag.is_some()
            || built.inputs.authorization.default_owner_pk_hash != [0; 32]
        {
            return Err("default owner is forbidden");
        }
        let pin = self.select(&built.inputs.transfer, built.public_input_hash, true)?;
        let proof = session(Some(pin))?
            .prove(&built.inputs)
            .map_err(|_| "anonymous proof request failed")?;
        pin.verify(proof, built.public_input_hash)
    }
}

#[cfg(test)]
mod tests {
    include!("tests.rs");
}
