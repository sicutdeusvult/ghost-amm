use super::{Address, AnonymousRingEddsaProofResult, BigUint, RING, RingTransferProofResult, hex};
use spr_client::{
    Proof, Prover, ProverClient, ProverExt, TransferInputs,
    prover::{ProverKeys, ProvingKeyFormat, known_proving_keys, verify_proof_statement},
};
use spr_interface::verifying_keys as vk;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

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
        sha256: "4b8aef1041505021e293579fdb44b68a3d045b86a1136632b0b80e87ab33c858",
    },
    Circuit {
        name: "transfer_ring_2_4.key",
        shape: (false, 2, 4),
        size: 17_437_749,
        sha256: "dcf605014f0f692c266fb0fc6d8c00e6ed314fdf44aa08ef3b0260aaa7c860ce",
    },
    Circuit {
        name: "transfer_ring_3_4.key",
        shape: (false, 3, 4),
        size: 25_460_471,
        sha256: "173e11da31931b66f3819e7dd5620de68560655faf88de9439e272ddaa4566e7",
    },
    Circuit {
        name: "transfer_eddsa_ring_1_2.key",
        shape: (true, 1, 2),
        size: 90_975_788,
        sha256: "7c1279993d4dbf7001fb53d772aaedd5e3298cc921c07172007d7a1aa1b073fe",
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

include!("transport.rs");

pub(super) struct Local {
    ring: BigUint,
}

impl Local {
    pub(super) fn new() -> Checked<Self> {
        if (RING == [84; 32]) != super::LOCAL_SPP_SOCKET.is_none() {
            return Err("wrong prover transport for ring");
        }
        for pin in &CIRCUITS {
            if !known_proving_keys()
                .any(|(name, hash)| name == pin.name && hex(&hash) == pin.sha256)
            {
                return Err("unrecognized SDK key");
            }
        }
        preflight()?;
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
