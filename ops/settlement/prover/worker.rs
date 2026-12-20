// Included only by the separately staged settlement candidate.
mod helius {
    include!("hosted.rs");
}

fn prove_signer(prover: &helius::Hosted, built: &RingTransferProofResult) -> TransactProof {
    let proof = prover.signed(built).expect("hosted ring proof rejected");
    ProofCompressed::try_from(proof)
        .expect("invalid ring encoding")
        .to_transact_proof()
}

fn prove_anonymous(
    prover: &helius::Hosted,
    built: &AnonymousRingEddsaProofResult,
) -> (TransactProof, Bsb22Commitment) {
    let proof = prover
        .anonymous(built)
        .expect("hosted anonymous proof rejected");
    ProofCompressed::try_from(proof)
        .expect("invalid anonymous encoding")
        .into_committed_transact_parts()
        .expect("missing anonymous proof commitment")
}
