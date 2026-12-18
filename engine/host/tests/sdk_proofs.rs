//! Check synthetic EdDSA spends produced by a separate SPR client.
//! The SVM test additionally checks statements against actual tree state.
use spr_client::prover::{Commitments, Proof, ProofCompressed, verify_proof_statement};
use spr_interface::instruction::{
    InterfaceTransfer,
    instruction_data::transact::{CircuitId, TransactIxData},
    tag,
};
use std::io::{self, Read};

fn take<const N: usize>(source: &mut impl Read) -> [u8; N] {
    let mut field = [0; N];
    source.read_exact(&mut field).expect("truncated test frame");
    field
}

fn verify(mut source: impl Read) {
    for name in ["buy", "withdraw", "sell"] {
        let expected = take::<32>(&mut source);
        let private_tx = take::<32>(&mut source);
        let proof = Proof {
            a: take(&mut source),
            b: take(&mut source),
            c: take(&mut source),
            commitment: Some(Commitments {
                commitment: take(&mut source),
                commitment_pok: take(&mut source),
            }),
        };
        let len = u16::from_le_bytes(take(&mut source)) as usize;
        assert!((2..=4096).contains(&len));
        let mut bytes = vec![0; len];
        source.read_exact(&mut bytes).unwrap();
        assert_eq!(bytes[..2], [3, tag::RING_TRANSACT]);
        let data = TransactIxData::deserialize(&bytes[2..]).expect("canonical ring data");
        assert_eq!(data.serialize().unwrap(), bytes[2..], "{name}");
        let CircuitId::AnonymousRingEddsa(1, 2, _, payload) = data.circuit else {
            panic!("expected anonymous ring EdDSA 1x2");
        };
        assert_eq!(data.private_tx_hash, private_tx);
        assert!(payload.default_owner_tag.is_none());
        assert_eq!((data.inputs.len(), data.tree_contexts.len()), (1, 1));
        if name == "withdraw" {
            assert_eq!(data.outputs.len(), 1);
            assert!(matches!(
                data.interface_transfers.as_slice(),
                [InterfaceTransfer::SolWithdrawal {
                    amount: 200_000_000
                }]
            ));
        } else {
            assert_eq!(data.outputs.len(), 2);
            assert!(data.interface_transfers.is_empty());
        }
        let (points, commitment) = ProofCompressed::try_from(proof)
            .unwrap()
            .into_committed_transact_parts()
            .unwrap();
        assert!(points == data.proof && commitment == payload.bsb22_commitment);
        let vk = data.circuit.verifying_key().expect("pinned key");
        verify_proof_statement(&proof, expected, vk).expect("invalid SDK proof");
        let mut altered = expected;
        altered[31] ^= 1;
        assert!(verify_proof_statement(&proof, altered, vk).is_err());
        let mut other = proof;
        other.c[63] ^= 1;
        assert!(verify_proof_statement(&other, expected, vk).is_err());
        println!("{name}: proof verified, modified statement and proof rejected");
    }
    assert_eq!(source.read(&mut [0]).unwrap(), 0, "unexpected frame");
}

#[test]
#[ignore = "provide a file containing synthetic public proofs only"]
fn client_proof_bundle() {
    let path = std::env::var_os("GHOST_TEST_SDK_PROOFS").expect("path to proofs.bin");
    verify(io::BufReader::new(std::fs::File::open(path).unwrap()));
}
