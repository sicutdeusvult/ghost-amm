//! Deterministic GHOST and SPR 0.10.0 instruction vectors for other SDKs.
//! Synthetic test identities, amounts and salts only. Never submit these bytes.
//! This is an encoding test. The proof and commitment slots are placeholders.
//! Reproduction and compatibility scope are in tools/sdk-vectors.md.
#![allow(dead_code, unused_imports)]
include!("../src/core.rs");

use serde_json::{Value, json};
use spr_instruction::instruction::{
    RingTransact, TransactInterfaceTransferAccounts, TransactSolTransferAccounts,
};
use spr_interface::instruction::instruction_data::transact::{InputUtxo, TreeContext};

fn instruction_json(ix: &Instruction) -> Value {
    let accounts: Vec<_> = ix.accounts.iter().map(|m| json!({
        "address": m.pubkey.to_string(),
        "writable": m.is_writable,
        "signer": m.is_signer,
    })).collect();
    json!({ "program": ix.program_id.to_string(), "accounts": accounts, "bytes": hex(&ix.data) })
}

fn order(side: u64, maker: &Wallet, n: u64) -> Order {
    Order {
        side, limit: 35_000_000 + n, expiry: 9_000 + n,
        nonce: 0xfeed_beef_0123_4567 + n, pay: maker.address,
    }
}

fn public_order(maker: &Wallet, market: &Market) -> Value {
    let terms = order(SIDE_BUY, maker, 0);
    let blinding = fe(123);
    let amount = 400_000_000;
    let encrypted = deposit_body(
        &maker.keys, &terms.hash(), &market.address, [42; 16],
        &order_body(&blinding, &terms),
    );
    let entry = RingAssetDeposit {
        asset: DepositAsset::Sol, view_tag: fe(10), amount, encrypted,
        owner_utxo_hash: owner_utxo_hash(&market.address.owner_hash().unwrap(), &blinding).unwrap(),
        ring_data_hash: terms.hash(),
    };
    let ix = deposit(&env(), maker.solana, vec![entry]);
    let leaf = note(&market.address, Some(&market_key()), Mint::SOL, amount, 0, blinding, Some(&terms));
    assert_eq!(&ix.data[..2], &[2, tag::RING_DEPOSIT]);
    assert_eq!(RingDepositIxData::deserialize(&ix.data[2..]).unwrap().deposits.len(), 1);
    json!({
        "instruction": instruction_json(&ix), "commitment": hex(&terms.hash()),
        "leaf": hex(&leaf.utxo_hash), "terms": hex(&terms.terms()),
    })
}

// The standard builder chooses a fresh salt. For reproducible *synthetic*
// ciphertext, re-encode every real output with the engine's own encoder and
// a distinct fixture salt. Do not touch the SDK or alter any production RNG.
fn reseal(inputs: &mut SppProofInputs, maker: &Wallet, nullifier: &[u8;32], n: u8) {
    let tx = maker.keys.get_transaction_viewing_key(nullifier).unwrap();
    let external = &mut inputs.external_data;
    external.salt = [n; 16];
    let encoder = ViewTags(external.resolved_owner_tags.clone());
    for (i, slot) in external.outputs.iter_mut().enumerate() {
        let o = &inputs.output_utxos[i];
        let plaintext = ConfidentialOutputPlaintext {
            asset_id: o.asset.asset_id, amount: o.amount, blinding: o.blinding,
            ring_program_id: o.ring_program_id, data: o.data.clone(),
        };
        let cx = ConfidentialEncode {
            tx: tx.clone(), recipient_pubkey: o.owner_address.unwrap().viewing_pubkey,
            salt: external.salt, slot_index: i as u32,
        };
        let message = encoder.encode_slot(&plaintext, encoder.0[i], &cx).unwrap();
        slot.data = Some(message.data);
    }
}

fn spend(maker: &Wallet, service: &Wallet, market: &Market, kind: &str, whole: bool, n: u64) -> Value {
    let e = env();
    let payer = Pubkey::new_from_array([3; 32]);
    let recipient = Pubkey::new_from_array([96; 32]);
    let (asset, total, terms) = match kind {
        "buy" => (Mint::SOL, 1_000_000_000, Some(order(SIDE_BUY, maker, n))),
        "sell" => (market.mint, 1_000_000, Some(order(SIDE_SELL, maker, n))),
        "exit" => (Mint::SOL, 1_000_000_000, None),
        _ => unreachable!(),
    };
    let spent = note(&maker.address, Some(&maker.key), asset, total, 0, fe(100 + n), None);
    let amount = if whole { total } else { total * 2 / 5 };
    let market_nk = market_key();
    let mut outs = vec![];
    if terms.is_some() {
        outs.push(Out {
            to: &market.address, key: Some(&market_nk), asset, amount, order: terms,
        });
    }
    if !whole {
        outs.push(Out {
            to: &maker.address, key: Some(&maker.key), asset, amount: total - amount, order: None,
        });
    }
    let sender = Sender { address: &maker.address, viewing: &maker.keys };
    let mut tags: Vec<_> = (0..outs.len()).map(|i| fe(300 + 2 * n + i as u64)).collect();
    let mut inputs = if kind == "exit" {
        // The host's ring_transaction helper only spends privately. For an
        // exit, declare the public SOL leg before the SDK computes change.
        let mut tx = ConfidentialTransaction::new_compact_with_ring(
            vec![spent.clone()], Address::new_from_array(payer.to_bytes()), Address::new_from_array(RING),
        ).unwrap().with_blinding_seed(fe(200 + n)).unwrap().with_output_tree_id(0).unwrap();
        tx.withdraw_sol(amount, Address::new_from_array(recipient.to_bytes())).unwrap();
        tx.pad_utxos_with_empty_outputs(Shape::new(1, 2), &maker.address).unwrap();
        let vk = maker.keys.get_transaction_viewing_key(&spent.nullifier).unwrap();
        tags.resize(2, [0; 32]);
        let mut prepared = OutputEncryption {
            sender: &maker.address, tx_viewing_key: &vk, encoder: &ViewTags(tags),
        }.encrypt(tx).unwrap();
        prepared.external_data.instruction_discriminator = tag::RING_TRANSACT;
        prepared.external_data.expiry_unix_ts = EXPIRY;
        prepared
    } else {
        ring_transaction(
            std::slice::from_ref(&spent), &payer, &sender, &outs, tags, Shape::new(1, 2), fe(200 + n), 1,
        ).proof_inputs
    };
    reseal(&mut inputs, maker, &spent.nullifier, n as u8);
    let external = &inputs.external_data;
    let message = inputs.message_hash().unwrap();
    let private_hash = inputs.padding_independent_private_tx_hash().unwrap();
    let data = TransactIxData {
        expiry_unix_ts: external.expiry_unix_ts,
        tx_viewing_pk: external.tx_viewing_pk, salt: external.salt,
        interface_transfers: external.interface_transfers.iter().map(|t| t.interface_transfer()).collect(),
        data_hash: external.data_hash, ring_data_hash: external.ring_data_hash,
        outputs: external.outputs.clone(), messages: external.messages.clone(),
        private_tx_hash: private_hash,
        circuit: CircuitId::AnonymousRingEddsa(1, 2, N_PUBLIC_SLOTS as u8, AnonymousRingEddsaProofData {
            bsb22_commitment: Bsb22Commitment { commitment: [0xd4; 32], commitment_pok: [0xe5; 32] },
            default_owner_tag: None,
        }),
        proof: TransactProof { a: [0xa1; 32], b: [0xb2; 128], c: [0xc3; 32] },
        inputs: vec![InputUtxo { nullifier_hash: spent.nullifier, tree_index: 0 }],
        tree_contexts: vec![TreeContext { utxo_tree_root_index: 3, nullifier_tree_root_index: 0 }],
    };
    assert_eq!(data.outputs.len(), outs.len());
    for (i, out) in outs.iter().enumerate() {
        let viewer = if out.order.is_some() { service } else { maker };
        let (opened, decoded) = scan(
            &viewer.keys, out.to, out.key, &[maker.address], &[asset], &data, i, 1 + i as u64,
        ).expect("decrypt real output and match its commitment");
        assert_eq!(opened.utxo.amount, out.amount);
        assert_eq!(decoded, out.order);
    }
    let ix = if kind == "exit" {
        let mut ix = RingTransact {
            payer, input_trees: vec![e.tree], output_tree: e.tree, ring_program_id: e.app,
            owner_signers: vec![], data: data.clone(),
            interface_transfer_accounts: vec![TransactInterfaceTransferAccounts::Sol(
                TransactSolTransferAccounts { recipient }
            )],
        }.instruction();
        ix.data.insert(0, 3); // GHOST wallet door
        ix
    } else {
        plain_door(&e, &payer, vec![], &data)
    };
    assert_eq!(&ix.data[..2], &[3, tag::RING_TRANSACT]);
    assert_eq!(TransactIxData::deserialize(&ix.data[2..]).unwrap(), data);
    json!({
        "kind": kind, "whole": whole, "id": n,
        "leaf": hex(&spent.utxo_hash), "nullifier": hex(&spent.nullifier),
        "privateHash": hex(&private_hash), "messageHash": hex(&message),
        "instruction": instruction_json(&ix),
    })
}

#[test]
fn rust_sdk_010_vectors() {
    let maker = wallet([31; 32]);
    let service = wallet([90; 32]);
    let market = market_at(&[71; 32], &service.address, 5);
    let mut cases = vec![];
    for kind in ["buy", "sell", "exit"] {
        for whole in [false, true] {
            cases.push(spend(&maker, &service, &market, kind, whole, 1 + cases.len() as u64));
        }
    }
    let vectors = json!({
        "schema": "ghost-spr-0.10.0-wire-v1",
        "coreSha256": hex(&digest_of(include_bytes!("../src/core.rs"))),
        "lockSha256": hex(&digest_of(include_bytes!("../Cargo.lock"))),
        "maker": maker.solana.to_string(), "market": market.solana.to_string(),
        "publicOrder": public_order(&maker, &market), "spends": cases,
    });
    let encoded = serde_json::to_string_pretty(&vectors).unwrap() + "\n";
    assert_eq!(
        hex(&digest_of(encoded.as_bytes())),
        "4894fe7980ee4a334abf178a4e6452a6ee89678c6fa890c7cee65da79a3c08e9",
        "Rust SDK output changed. Review the instruction and fixture changes before updating the digest."
    );
    println!("GHOST_SDK_VECTORS_BEGIN\n{encoded}GHOST_SDK_VECTORS_END");
}
