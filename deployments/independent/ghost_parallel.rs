//! Distributed test for the pinned forester. Synthetic fixtures only.
//! Four workers prove disjoint positions on the same chain of roots. A single
//! collector applies the full ordered sequence to a fresh native pool tree.

mod parallel_tree;
mod parallel_worker;

use serde_json::{json, Value};
use spr_tree::nullifier_tree::{
    merkle_tree_update::InstructionDataBatchNullifyInputs as Update, proof::NullifierTreeProof,
};
use std::{
    env, fs,
    path::PathBuf,
    time::{Instant, SystemTime, UNIX_EPOCH},
};

const LANES: usize = 4;
const BATCHES: usize = 210;
const WINDOW: usize = 100;
const ENTRIES_PER_FILL: u64 = 3;
const TARGET: u64 = 100;

fn bytes<const N: usize>(v: &Value) -> [u8; N] {
    let mut field = [0; N];
    hex::decode_to_slice(v.as_str().unwrap(), &mut field).unwrap();
    field
}

fn ordered(files: &[Value]) -> Vec<Update> {
    assert_eq!(files.len(), LANES);
    let mut updates = vec![None; BATCHES];
    for (lane, file) in files.iter().enumerate() {
        assert_eq!(file["lane"].as_u64(), Some(lane as u64));
        assert_eq!(file["lanes"].as_u64(), Some(LANES as u64));
        let duration = file["elapsed_us"].as_u64().unwrap();
        let rows = file["batches"].as_array().unwrap();
        assert_eq!(rows.len(), (BATCHES - lane).div_ceil(LANES));
        let mut previous = 0;
        for (offset, row) in rows.iter().enumerate() {
            let i = offset * LANES + lane;
            assert_eq!(row["i"].as_u64(), Some(i as u64));
            let ready = row["ready_us"].as_u64().unwrap();
            assert!(ready > previous && ready <= duration);
            previous = ready;
            let update = Update {
                old_root: bytes(&row["old_root"]),
                new_root: bytes(&row["new_root"]),
                zkp_batch_index: (i % WINDOW) as u16,
                proof: NullifierTreeProof {
                    a: bytes(&row["a"]),
                    b: bytes(&row["b"]),
                    c: bytes(&row["c"]),
                },
            };
            assert!(updates[i].replace(update).is_none());
        }
    }
    updates.into_iter().map(Option::unwrap).collect()
}

fn directory() -> PathBuf {
    PathBuf::from(env::var_os("GHOST_TEST_DIR").expect("synthetic run directory"))
}

#[test]
#[ignore = "one worker per runner"]
fn prove_lane() {
    let lane: usize = env::var("GHOST_LANE").unwrap().parse().unwrap();
    assert!(lane < LANES);
    parallel_worker::run(&directory(), lane, LANES);
}

fn pace(entries: u64, wall_ms: u64) -> (f64, bool) {
    assert!(wall_ms > 0);
    let units = u128::from(entries) * 60_000;
    let denominator = u128::from(wall_ms) * u128::from(ENTRIES_PER_FILL);
    (
        units as f64 / denominator as f64,
        units >= denominator * u128::from(TARGET),
    )
}

#[test]
#[ignore = "requires the four proof sets from this run"]
fn collect() {
    let clock = Instant::now();
    let dir = directory();
    let start: u64 = env::var("GHOST_STARTED_MS").unwrap().parse().unwrap();
    let files: Vec<Value> = (0..LANES)
        .map(|lane| {
            let path = dir.join(format!("proofs-{lane}.json"));
            let meta = path.symlink_metadata().unwrap();
            assert!(meta.is_file() && meta.len() <= 128_000);
            serde_json::from_slice(&fs::read(path).unwrap()).unwrap()
        })
        .collect();
    let elapsed: Vec<_> = files
        .iter()
        .map(|f| f["elapsed_us"].as_u64().unwrap())
        .collect();
    let tree = parallel_tree::apply(ordered(&files));
    let verify_ms = u64::try_from(clock.elapsed().as_millis()).unwrap();
    let end = u64::try_from(
        SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_millis(),
    )
    .unwrap();
    let wall_ms = end.checked_sub(start).expect("clock mismatch");
    assert!(wall_ms >= elapsed.iter().max().unwrap() / 1000 + verify_ms);
    let entries = tree["nullifiers"].as_u64().unwrap();
    assert_eq!(entries, 2100);
    let (rate, met) = pace(entries, wall_ms);
    let report = json!({
        "schema": 1, "synthetic": true, "release": "BLOCKED", "trades_submitted": 0,
        "queue": 1000, "proof_batch": 10, "lanes": LANES, "lane_us": elapsed,
        "started_ms": start, "verified_ms": end, "wall_ms": wall_ms, "collector_ms": verify_ms,
        "tree": tree, "entries_per_second": entries as f64 * 1000.0 / wall_ms as f64,
        "entries_per_fill": ENTRIES_PER_FILL, "equivalent_fills_per_minute": rate,
        "target_equivalent_fills_per_minute": TARGET, "average_met": met,
    });
    println!("GHOST_PARALLEL {report}");
    let out = fs::OpenOptions::new()
        .create_new(true)
        .write(true)
        .open(dir.join("summary.json"))
        .unwrap();
    serde_json::to_writer_pretty(out, &report).unwrap();
}

#[test]
fn check_rate_threshold() {
    assert_eq!(pace(2100, 420_000), (100.0, true));
    assert!(!pace(2100, 420_001).1);
    assert!(pace(2100, 419_999).1);
}

#[test]
fn reject_incomplete_or_reassigned_work() {
    // Only the shape parser is tested here. These are never passed to the verifier.
    let mut files: Vec<_> = (0..LANES)
        .map(|lane| {
            let rows: Vec<_> = (lane..BATCHES).step_by(LANES).map(|i| json!({
            "i": i, "old_root": "00".repeat(32), "new_root": "00".repeat(32),
            "a": "00".repeat(32), "b": "00".repeat(128), "c": "00".repeat(32), "ready_us": i+1
        })).collect();
            json!({"lanes":LANES, "lane":lane, "elapsed_us":BATCHES, "batches":rows})
        })
        .collect();
    assert_eq!(ordered(&files).len(), BATCHES);
    assert!(std::panic::catch_unwind(|| ordered(&files[..3])).is_err());
    files[1]["batches"][0]["i"] = json!(0);
    assert!(std::panic::catch_unwind(|| ordered(&files)).is_err());
    files[1]["batches"][0]["i"] = json!(1);
    files[3]["batches"].as_array_mut().unwrap().pop();
    assert!(std::panic::catch_unwind(|| ordered(&files)).is_err());
}
