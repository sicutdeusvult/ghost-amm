//! Integration test for the pinned spr-forester-prover crate.
//! Times one local worker and the native tree verifier on a synthetic backlog.
//! No RPC, transaction submission, PDA closure or validator timing is included.

use serde_json::json;
use spr_forester_prover::{build_inputs, reference_nullifier_tree, ProverClient};
use spr_hasher::{sha256::Sha256BE, Hasher};
use spr_interface::state::{default_tree_fees, discriminator::TREE_ACCOUNT_DISCRIMINATOR};
use spr_tree::{
    nullifier_tree::{
        error::NullifierTreeError, layout::NullifierTreeLayout,
        merkle_tree_update::InstructionDataBatchNullifyInputs, proof::NullifierTreeProof,
    },
    NullifierTreeInitParams, TreeAccount,
};
use std::{collections::BTreeSet, env, fs::OpenOptions, path::PathBuf, time::Instant};

const TREE: [u8; 32] = [7; 32];
const QUEUE: usize = 1_000;
const WIDTH: usize = 10;
const WINDOW: usize = QUEUE / WIDTH;
const BATCHES: usize = 2 * WINDOW + 10;

fn check_backpressure(tree: &mut NullifierTreeLayout<WINDOW>, next: &[u8; 32]) {
    let before = *tree;
    assert_eq!(
        tree.insert_nullifier_into_queue(next),
        Err(NullifierTreeError::BatchNotReady)
    );
    assert_eq!(*tree, before);
}

fn milliseconds(us: u64) -> f64 {
    us as f64 / 1000.0
}

#[test]
fn ghost_throughput() {
    let report = PathBuf::from(env::var_os("GHOST_REPORT").expect("output JSON path"));
    let keys = PathBuf::from(env::var_os("FORESTER_TEST_KEYS_DIR").expect("pinned key directory"));
    let prover = ProverClient::local(keys).unwrap();
    let mut reference = reference_nullifier_tree(40).unwrap();
    let params = NullifierTreeInitParams {
        input_queue_batch_size: QUEUE as u64,
        input_queue_zkp_batch_size: WIDTH as u64,
        height: 40,
    };
    let mut bytes = vec![0; TreeAccount::account_size()];
    assert_eq!(bytes.len(), 40_080);
    let mut account = TreeAccount::init(
        &mut bytes,
        TREE_ACCOUNT_DISCRIMINATOR,
        32,
        TREE,
        0,
        params,
        default_tree_fees(),
    )
    .unwrap();
    let tree = account.nullifier_tree();
    let values: Vec<_> = (0..(BATCHES * WIDTH) as u64)
        .map(|i| Sha256BE::hashv(&[b"ghost/compact-tree/v1", &i.to_be_bytes()]).unwrap())
        .collect();
    assert_eq!(values.iter().collect::<BTreeSet<_>>().len(), values.len());
    assert!(!values.contains(&[0; 32]));

    // Both alternating buffers fill while the forester is stopped. Space
    // becomes available only when an entire window has been applied.
    for (i, value) in values[..2 * QUEUE].iter().enumerate() {
        assert_eq!(
            tree.insert_nullifier_into_queue(value).unwrap(),
            i as u64 + 1
        );
    }
    check_backpressure(tree, &values[2 * QUEUE]);
    let mut batch_us = Vec::with_capacity(BATCHES);
    for i in 0..BATCHES {
        let started = Instant::now();
        let pending = tree.pending_batch_index as usize;
        let index = tree
            .get_pending_batch()
            .unwrap()
            .get_first_ready_zkp_batch()
            .unwrap();
        assert_eq!((pending, index as usize), (i / WINDOW % 2, i % WINDOW));
        let old_root = tree.get_root().unwrap();
        assert_eq!(old_root, reference.root());
        let (inputs, new_root) = build_inputs(
            &mut reference,
            tree.next_index,
            tree.height,
            tree.get_hash_chain(pending, index as usize).unwrap(),
            old_root,
            &values[i * WIDTH..(i + 1) * WIDTH],
        )
        .unwrap();
        let proof = prover.prove_batch_address_append(&inputs).unwrap();
        let update = InstructionDataBatchNullifyInputs {
            new_root,
            old_root,
            zkp_batch_index: index as u16,
            proof: NullifierTreeProof {
                a: proof.a,
                b: proof.b,
                c: proof.c,
            },
        };
        let event = tree.update_tree_from_queue(TREE, update).unwrap().unwrap();
        let elapsed = u64::try_from(started.elapsed().as_micros()).unwrap();
        assert!(elapsed > 0);
        batch_us.push(elapsed);

        assert_eq!(event.num_update, 1);
        assert_eq!(event.new_root, reference.root());
        assert_eq!(tree.get_root(), Some(reference.root()));
        assert_eq!(tree.next_index, ((i + 1) * WIDTH + 1) as u64);
        assert_eq!(tree.sequence_number, (i + 1) as u64);
        let completed = (i + 1) / WINDOW;
        let watermark = if completed == 0 {
            0
        } else {
            (completed - 1) * QUEUE + 1
        };
        assert_eq!(tree.close_before_index, watermark as u64);
        tree.validate().unwrap();
        if i == 0 || (i + 1) % 10 == 0 {
            eprintln!(
                "Verified {} batches, {} nullifiers",
                i + 1,
                tree.next_index - 1
            );
        }

        if i == 0 {
            // An exact replay is idempotent. The same proof cannot advance
            // the next position, which has a different queued statement.
            let before = *tree;
            assert!(tree.update_tree_from_queue(TREE, update).unwrap().is_none());
            let wrong = InstructionDataBatchNullifyInputs {
                zkp_batch_index: 1,
                ..update
            };
            assert!(matches!(
                tree.update_tree_from_queue(TREE, wrong),
                Err(NullifierTreeError::ProofVerificationFailed)
            ));
            assert_eq!(*tree, before);
        }
        if i + 1 == WINDOW - 1 {
            check_backpressure(tree, &values[2 * QUEUE]);
        }
        if i + 1 == WINDOW {
            for (offset, value) in values[2 * QUEUE..].iter().enumerate() {
                let expected = 2 * QUEUE + offset + 1;
                assert_eq!(
                    tree.insert_nullifier_into_queue(value).unwrap(),
                    expected as u64
                );
            }
            assert_eq!(tree.batches[0].start_index, (2 * QUEUE + 1) as u64);
        }
    }
    assert_eq!(tree.queue_next_index, tree.next_index);
    assert_eq!(
        tree.get_pending_batch()
            .unwrap()
            .get_num_ready_zkp_updates(),
        0
    );

    let total: u64 = batch_us.iter().sum();
    let mut warm = batch_us[1..].to_vec();
    warm.sort_unstable();
    let mut summary = json!({
        "schema": 1,
        "synthetic": true,
        "release": "BLOCKED",
        "queue": QUEUE,
        "proof_batch": WIDTH,
        "batches": BATCHES,
        "nullifiers": values.len(),
        "initial_backlog": 2 * QUEUE,
        "reused_slots": values.len() - 2 * QUEUE,
        "close_before_index": tree.close_before_index,
        "final_root": hex::encode(reference.root()),
        "first_ms": milliseconds(batch_us[0]),
        "warm_median_ms": milliseconds(warm[warm.len()/2]),
        "warm_p95_ms": milliseconds(warm[(warm.len()*95).div_ceil(100)-1]),
        "warm_max_ms": milliseconds(*warm.last().unwrap()),
        "first_window_ms": milliseconds(batch_us[..WINDOW].iter().sum()),
        "second_window_ms": milliseconds(batch_us[WINDOW..2*WINDOW].iter().sum()),
        "total_ms": milliseconds(total),
        "nullifiers_per_second": values.len() as f64 * 1e6 / total as f64,
        "warm_nullifiers_per_second": (warm.len() * WIDTH) as f64 * 1e6 / (total - batch_us[0]) as f64,
    });
    println!("GHOST_THROUGHPUT {summary}");
    summary["batch_us"] = json!(batch_us);
    let output = OpenOptions::new()
        .create_new(true)
        .write(true)
        .open(report)
        .unwrap();
    serde_json::to_writer_pretty(output, &summary).unwrap();
}
