// Test-only module on a disposable copy of ghost-service. No RPC, outbound
// socket or user input. Dummy proofs and blockhashes can never settle.
use super::*;
use spr_interface::instruction::instruction_data::transact::{
    InputUtxo, TransactOutput, TreeContext,
};

fn instruction(market: &Market, refund: bool, tag: u8) -> Instruction {
    let (n, m, size) = if refund { (1, 2, 1) } else { (3, 4, 4) };
    let tx = TransactIxData {
        // Both guest boots start on 2026-01-01. The restarted client presents
        // exactly the same bytes even though its recent blockhash changes.
        expiry_unix_ts: 1_767_225_765,
        tx_viewing_pk: [2; 33],
        salt: [tag; 16],
        interface_transfers: vec![],
        data_hash: None,
        ring_data_hash: None,
        outputs: (0..size)
            .map(|i| TransactOutput {
                utxo_hash: [10 + i; 32],
                owner_tag: OwnerTag::Inline([1; 32]),
                data: Some(vec![2; 100]),
            })
            .collect(),
        messages: vec![],
        private_tx_hash: [6; 32],
        circuit: CircuitId::ConfidentialRingEddsa(n, m, N_PUBLIC_SLOTS as u8),
        proof: TransactProof {
            a: [1; 32],
            b: [2; 128],
            c: [3; 32],
        },
        inputs: (0..n)
            .map(|i| InputUtxo {
                nullifier_hash: [1 + i; 32],
                tree_index: 0,
            })
            .collect(),
        tree_contexts: vec![TreeContext {
            utxo_tree_root_index: 0,
            nullifier_tree_root_index: 1,
        }],
    };
    let payer = custody::payer();
    let accounts = door_accounts(&env(), &payer, &market.solana, &tx);
    let pay = payload(&[1; PROOF_BYTES], &tx.serialize().unwrap());
    if refund {
        refund_door_with(&env(), &payer, &market.base, 100, &[1; 32], &pay, &accounts)
    } else {
        let mut fresh = [1; FRESH];
        fresh[33..41].copy_from_slice(&100u64.to_le_bytes());
        fresh[41..49].copy_from_slice(&132u64.to_le_bytes());
        market_door_with(&env(), &market.solana, &payer, &fresh, &pay, &accounts)
    }
}

#[test]
#[ignore = "only the no-NIC synthetic QEMU guest supplies an offline supervisor"]
fn socket_roundtrip() {
    assert_eq!(
        fs::read_to_string("/sys/class/dmi/id/product_name")
            .unwrap()
            .trim(),
        "Ghost disposable NVMe drill"
    );
    let fresh = fs::read_to_string("/proc/cmdline")
        .unwrap()
        .split_whitespace()
        .any(|item| item == "ghost_pin=fresh");
    let master = custody::master("/run/ghost-worker-secrets/master");
    let me = wallet(service_identity(&master));
    custody::check_identity(&me);
    let market = market_at(&[43; 32], &me.address, 1);
    let order = Order {
        side: SIDE_BUY,
        limit: u64::MAX,
        expiry: 147,
        nonce: 1,
        pay: wallet([44; 32]).address,
    };
    let row = trade_row(
        &open_row(300, [100, 132]).after(),
        300,
        &order,
        1_000_000,
        [100, 132],
    )
    .unwrap();
    // The Rust controller and Python limits journal share the fixed slot
    // sample. A repeat is idempotent and a second order exceeds the budget.
    runtime::gate();
    assert_eq!(runtime::permit(&market, &row, 104, &[51; 32]), fresh);
    // The halted snapshot on the second boot cannot admit another fill.
    assert_eq!(runtime::permit(&market, &row, 104, &[51; 32]), fresh);
    assert!(!runtime::permit(&market, &row, 104, &[52; 32]));
    runtime::window(104, 100, 132);
    let sign = |ix: &Instruction, hash| custody::request(ix, &[hash; 32], &market.solana, 132);
    let buy = instruction(&market, false, 1);
    if fresh {
        sign(&buy, 21).expect("buy authorization");
    } else {
        // This is a new process, but the signer's disk still has the first reservation.
        assert_eq!(sign(&buy, 22).unwrap_err(), "signer refused");
        assert!(runtime::refund(
            &market,
            &Order {
                expiry: 100,
                ..order
            },
            104,
            300
        ));
        sign(&instruction(&market, true, 2), 23).expect("refund authorization");
        assert!(sign(&instruction(&market, true, 3), 24).is_err());
    }
}
