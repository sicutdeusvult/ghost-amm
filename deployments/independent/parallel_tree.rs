//! Independent, ordered acceptance of the synthetic 40×10 forester workload.
//! Times here start after proof collection. The caller times the entire run.

use num_bigint::BigUint;
use serde_json::{json, Value};
use spr_forester_prover::reference_nullifier_tree;
use spr_hasher::{hash_chain::create_hash_chain_4_from_slice, sha256::Sha256BE, Hasher};
use spr_interface::state::{default_tree_fees, discriminator::TREE_ACCOUNT_DISCRIMINATOR};
use spr_tree::{
    nullifier_tree::{
        error::NullifierTreeError, layout::NullifierTreeLayout,
        merkle_tree_update::InstructionDataBatchNullifyInputs,
    },
    NullifierTreeInitParams, TreeAccount,
};
use std::{collections::BTreeSet, time::Instant};

const TREE: [u8; 32] = [7; 32];
const QUEUE: usize = 1_000;
const WIDTH: usize = 10;
const WINDOW: usize = QUEUE / WIDTH;
const BATCHES: usize = 2 * WINDOW + 10;
const SERIAL_ROOT: &str = "00661afff764863080a8f3f15292b31a076f7c712d507611835b413fb2adaf95";

pub fn values() -> Vec<[u8; 32]> {
    let rows: Vec<_> = (0..(BATCHES * WIDTH) as u64)
        .map(|i| Sha256BE::hashv(&[b"ghost/compact-tree/v1", &i.to_be_bytes()]).unwrap())
        .collect();
    assert_eq!(rows.iter().collect::<BTreeSet<_>>().len(), rows.len());
    assert!(!rows.contains(&[0; 32]));
    rows
}

fn check_full(tree: &mut NullifierTreeLayout<WINDOW>, next: &[u8; 32]) {
    let before = *tree;
    assert_eq!(
        tree.insert_nullifier_into_queue(next),
        Err(NullifierTreeError::BatchNotReady)
    );
    assert_eq!(*tree, before);
}

pub fn apply(updates: Vec<InstructionDataBatchNullifyInputs>) -> Value {
    let started = Instant::now();
    assert_eq!(updates.len(), BATCHES);
    let rows = values();
    let mut reference = reference_nullifier_tree(40).unwrap();
    let mut bytes = vec![0; TreeAccount::account_size()];
    assert_eq!(bytes.len(), 40_080);
    let mut account = TreeAccount::init(
        &mut bytes,
        TREE_ACCOUNT_DISCRIMINATOR,
        32,
        TREE,
        0,
        NullifierTreeInitParams {
            input_queue_batch_size: QUEUE as u64,
            input_queue_zkp_batch_size: WIDTH as u64,
            height: 40,
        },
        default_tree_fees(),
    )
    .unwrap();
    let tree = account.nullifier_tree();
    for (i, row) in rows[..2 * QUEUE].iter().enumerate() {
        assert_eq!(tree.insert_nullifier_into_queue(row).unwrap(), i as u64 + 1);
    }
    check_full(tree, &rows[2 * QUEUE]);
    let mut first_buffer_us = None;
    for (i, update) in updates.into_iter().enumerate() {
        let pending = i / WINDOW % 2;
        let index = i % WINDOW;
        assert_eq!(tree.pending_batch_index as usize, pending);
        assert_eq!(
            tree.get_pending_batch()
                .unwrap()
                .get_first_ready_zkp_batch()
                .unwrap() as usize,
            index
        );
        assert_eq!(usize::from(update.zkp_batch_index), index);
        assert_eq!(tree.next_index, (i * WIDTH + 1) as u64);
        assert_eq!(tree.get_root(), Some(reference.root()));
        assert_eq!(update.old_root, reference.root());

        // Derive the expected queue and root from the serial fixture, without
        // trusting the worker's witness, ordering or returned roots.
        let batch = &rows[i * WIDTH..(i + 1) * WIDTH];
        assert_eq!(
            tree.get_hash_chain(pending, index),
            Some(create_hash_chain_4_from_slice(batch).unwrap())
        );
        for value in batch {
            reference.append(&BigUint::from_bytes_be(value)).unwrap();
        }
        assert_eq!(update.new_root, reference.root());
        // The native program path verifies each proof against the queued
        // statement. A cached or skipped batch cannot count toward throughput.
        let event = tree.update_tree_from_queue(TREE, update).unwrap().unwrap();
        assert_eq!(event.num_update, 1);
        assert_eq!(event.new_root, reference.root());
        assert_eq!(tree.get_root(), Some(reference.root()));
        assert_eq!(tree.sequence_number, (i + 1) as u64);
        assert_eq!(tree.next_index, ((i + 1) * WIDTH + 1) as u64);
        let watermark = match (i + 1) / WINDOW {
            0 => 0,
            1 => 1,
            2 => QUEUE + 1,
            _ => unreachable!(),
        };
        assert_eq!(tree.close_before_index, watermark as u64);
        tree.validate().unwrap();

        if i == 0 {
            let before = *tree;
            assert!(tree.update_tree_from_queue(TREE, update).unwrap().is_none());
            assert_eq!(*tree, before);
            let misplaced = InstructionDataBatchNullifyInputs {
                zkp_batch_index: 1,
                ..update
            };
            assert!(matches!(
                tree.update_tree_from_queue(TREE, misplaced),
                Err(NullifierTreeError::ProofVerificationFailed)
            ));
            assert_eq!(*tree, before);
        }
        if i + 1 == WINDOW - 1 {
            check_full(tree, &rows[2 * QUEUE]);
        }
        if i + 1 == WINDOW {
            first_buffer_us = Some(u64::try_from(started.elapsed().as_micros()).unwrap());
            for (offset, row) in rows[2 * QUEUE..].iter().enumerate() {
                assert_eq!(
                    tree.insert_nullifier_into_queue(row).unwrap(),
                    (2 * QUEUE + offset + 1) as u64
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
    let final_root = hex::encode(tree.get_root().unwrap());
    assert_eq!(final_root, SERIAL_ROOT);
    json!({
        "final_root": final_root,
        "applied": tree.sequence_number,
        "nullifiers": tree.next_index - 1,
        "close_before_index": tree.close_before_index,
        "first_buffer_us": first_buffer_us.unwrap(),
    })
}
