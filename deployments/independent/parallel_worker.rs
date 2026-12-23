//! One native synthetic proof lane. Never reads a signer or submits a transaction.
use serde_json::json;
use spr_forester_prover::{
    build_inputs, reference_nullifier_tree, BatchAddressAppendInputs, ProverClient,
};
use spr_hasher::hash_chain::create_hash_chain_4_from_slice;
use std::{
    env,
    fs::OpenOptions,
    path::{Path, PathBuf},
    sync::mpsc::sync_channel,
    thread,
    time::Instant,
};

const BATCHES: usize = 210;
const WIDTH: usize = 10;
const HEIGHT: u32 = 40;

struct Job {
    i: usize,
    old_root: [u8; 32],
    new_root: [u8; 32],
    inputs: BatchAddressAppendInputs,
}

pub fn run(dir: &Path, lane: usize, lanes: usize) {
    assert!((1..=BATCHES).contains(&lanes) && lane < lanes);
    let start = Instant::now();
    let keys = PathBuf::from(env::var_os("FORESTER_TEST_KEYS_DIR").expect("pinned key directory"));
    let values = crate::parallel_tree::values();
    assert_eq!(values.len(), BATCHES * WIDTH);
    let count = (BATCHES - lane).div_ceil(lanes);
    let last = lane + (count - 1) * lanes;

    // Keep witness preparation in order. One proof may run while the next
    // witness waits in the bounded channel. Every lane walks the same roots.
    let batches = thread::scope(|scope| {
        let (send, receive) = sync_channel::<Job>(1);
        let proving = scope.spawn(move || {
            let prover = ProverClient::local(keys).unwrap();
            let mut rows = Vec::with_capacity(count);
            let mut previous = 0;
            for Job {
                i,
                old_root,
                new_root,
                inputs,
            } in receive
            {
                assert_eq!(i, lane + rows.len() * lanes);
                // The pinned client verifies the proof against the on-chain
                // key and the witness's public input hash before returning.
                let proof = prover.prove_batch_address_append(&inputs).unwrap();
                let ready_us = u64::try_from(start.elapsed().as_micros()).unwrap();
                assert!(ready_us > previous);
                previous = ready_us;
                rows.push(json!({
                    "i": i, "old_root": hex::encode(old_root), "new_root": hex::encode(new_root),
                    "a": hex::encode(proof.a), "b": hex::encode(proof.b), "c": hex::encode(proof.c),
                    "ready_us": ready_us,
                }));
                if rows.len() % 10 == 0 || rows.len() == count {
                    eprintln!("Lane {lane}: verified {}/{count} proof batches", rows.len());
                }
            }
            assert_eq!(rows.len(), count);
            rows
        });
        let mut reference = reference_nullifier_tree(HEIGHT).unwrap();
        for (i, chunk) in values.chunks_exact(WIDTH).take(last + 1).enumerate() {
            let old_root = reference.root();
            let (inputs, new_root) = build_inputs(
                &mut reference,
                (i * WIDTH + 1) as u64,
                HEIGHT,
                create_hash_chain_4_from_slice(chunk).unwrap(),
                old_root,
                chunk,
            )
            .unwrap();
            assert_eq!(new_root, reference.root());
            if i % lanes == lane {
                send.send(Job {
                    i,
                    old_root,
                    new_root,
                    inputs,
                })
                .unwrap();
            }
        }
        drop(send);
        proving.join().unwrap()
    });
    let elapsed_us = u64::try_from(start.elapsed().as_micros()).unwrap();
    let file = OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(dir.join(format!("proofs-{lane}.json")))
        .unwrap();
    serde_json::to_writer(
        file,
        &json!({
            "lane": lane, "lanes": lanes, "batches": batches, "elapsed_us": elapsed_us,
        }),
    )
    .unwrap();
}
