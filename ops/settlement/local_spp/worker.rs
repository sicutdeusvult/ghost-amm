// Included only by the separately staged settlement candidate.
mod local_spp {
    include!("local.rs");
}

fn local_prover() -> local_spp::Local {
    local_spp::Local::new().expect("local prover unavailable")
}

fn prove_signer(prover: &local_spp::Local, built: &RingTransferProofResult) -> TransactProof {
    let proof = prover.signed(built).expect("local ring proof rejected");
    ProofCompressed::try_from(proof)
        .expect("invalid ring encoding")
        .to_transact_proof()
}

fn prove_anonymous(
    prover: &local_spp::Local,
    built: &AnonymousRingEddsaProofResult,
) -> (TransactProof, Bsb22Commitment) {
    let proof = prover
        .anonymous(built)
        .expect("local anonymous proof rejected");
    ProofCompressed::try_from(proof)
        .expect("invalid anonymous encoding")
        .into_committed_transact_parts()
        .expect("missing anonymous proof commitment")
}
