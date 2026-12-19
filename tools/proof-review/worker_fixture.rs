//! Public, disposable inputs for a worker reading a real local Agave ledger.
//! Staged in engine/host/tests with the pinned deployment program ID.
#![allow(dead_code, unused_imports)]
include!("../src/core.rs");

use base64::{Engine as _, engine::general_purpose::STANDARD};
include!("../src/node.rs");
include!("../src/door.rs");
include!("../src/service.rs");

fn public_instruction(ix: &Instruction) -> Value {
    let accounts: Vec<_> = ix.accounts.iter().map(|m| {
        (m.pubkey.to_string(), m.is_signer, m.is_writable)
    }).collect();
    json!({
        "program": ix.program_id.to_string(),
        "accounts": accounts,
        "data": STANDARD.encode(&ix.data),
    })
}

#[test]
fn worker_fixture() {
    let path = PathBuf::from(std::env::var_os("GHOST_FIXTURE_CREATION").unwrap());
    let doc: Value = serde_json::from_slice(&fs::read(path).unwrap()).unwrap();
    let e = env();
    assert_eq!(e.app.to_string(), "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp");
    let creator = wallet([43; 32]);
    let scanner = wallet([47; 32]);
    let worker = wallet(service_identity(&[83u8; 32]));
    let platform = wallet([49; 32]);
    let mint: Pubkey = doc["mint"].as_str().unwrap().parse().unwrap();
    let source: Pubkey = doc["source"].as_str().unwrap().parse().unwrap();
    let market = market_at(&mint.to_bytes(), &worker.address, 2);
    assert_eq!(doc["market"], market.solana.to_string());
    assert_eq!(source, pda::associated_token_address(&creator.solana, &mint));
    let decode = |key: &str| {
        assert_eq!(doc[key]["program"], e.app.to_string());
        STANDARD.decode(doc[key]["data"].as_str().unwrap()).unwrap()
    };
    let create = decode("create");
    let funding = decode("deposit");
    assert_eq!(create[..3], [4, 44, 1]);
    assert_eq!(funding[..2], [2, tag::RING_DEPOSIT]);
    let original = RingDepositIxData::deserialize(&funding[2..]).unwrap();
    assert_eq!((original.assets.len(), original.deposits.len()), (2, 2));
    let owner = market.address.owner_hash().unwrap();
    let make = |index: u8, asset: DepositAsset, amount: u64,
                blinding: [u8; 32], order: Option<Order>| {
        // The viewing identity changes while the PDA still owns the notes.
        // These deterministic tags and salts are only for this public fixture.
        let body = match &order {
            Some(o) => order_body(&blinding, o),
            None => creation_body(&blinding),
        };
        let context = tagged("worker fixture context", &[&[index]]);
        RingAssetDeposit {
            asset, amount,
            view_tag: tagged("worker fixture tag", &[&[index]]),
            encrypted: deposit_body(
                &creator.keys, &context, &market.address, [90 + index; 16], &body,
            ),
            owner_utxo_hash: owner_utxo_hash(&owner, &blinding).unwrap(),
            ring_data_hash: order.map_or([0; 32], |o| o.hash()),
        }
    };
    let mut entries = Vec::new();
    let mut tree = Tree::new();
    for (i, d) in original.deposits.iter().enumerate() {
        assert_eq!((d.asset_index, d.amount), ([1, 0][i], [SUPPLY, DUST][i]));
        let entry = Entry {
            amount: d.amount, ring_data_hash: &d.ring_data_hash,
            owner_utxo: &d.owner_utxo_hash, body: &d.encrypted,
        };
        let body = open_entry(&scanner.keys, &entry).expect("archived creation body");
        let note = scan_creation(
            &body, &market.address, [market.mint, Mint::SOL][i], &entry, i as u64,
        ).expect("archived commitment");
        let offset = 67 + 32 * i;
        assert_eq!(rev(&note.utxo_hash), create[offset..offset+32]);
        tree.append(&note.utxo_hash);
        let asset = if i == 0 {
            DepositAsset::Spl(DepositSplAccounts { mint, user_token: source, token_program: e.token })
        } else {
            DepositAsset::Sol
        };
        entries.push(make(i as u8, asset, d.amount, note.utxo.blinding, None));
    }
    assert_eq!(hex(&tree.root()), doc["root"]);
    let supply = deposit(&e, creator.solana, entries);
    let deposit_json = public_instruction(&supply);
    assert_eq!(deposit_json["accounts"], doc["deposit"]["accounts"]);
    assert_ne!(supply.data, funding);

    // Scan the *serialized* instructions and reconstruct the root from zero.
    let mut replay = Tree::new();
    let mut spent_ids = HashSet::new();
    let mut scan_ix = |ix: &Instruction, expected: Option<Order>| {
        assert_eq!(ix.program_id, e.app);
        assert_eq!(ix.data[..2], [2, tag::RING_DEPOSIT]);
        let tx = RingDepositIxData::deserialize(&ix.data[2..]).unwrap();
        let count = if expected.is_some() { 1 } else { 2 };
        assert_eq!((tx.assets.len(), tx.deposits.len()), (count, count));
        assert!(matches!(tx.assets[0], DepositAssetKind::Sol));
        for (i, d) in tx.deposits.iter().enumerate() {
            let entry = Entry {
                amount: d.amount, ring_data_hash: &d.ring_data_hash,
                owner_utxo: &d.owner_utxo_hash, body: &d.encrypted,
            };
            let plain = open_entry(&worker.keys, &entry).expect("worker reads deposit");
            let leaf = replay.leaves;
            let note = if let Some(order) = expected {
                assert_eq!(d.asset_index, 0);
                assert_eq!(d.amount, [400_000_000, 100_000_000, 200_000_000][leaf as usize - 2]);
                let (note, decoded) = scan_deposit(
                    &plain, &market.address, Mint::SOL, &entry, leaf,
                ).expect("worker reads buy");
                assert_eq!(decoded, order);
                note
            } else {
                assert!(matches!(tx.assets[1], DepositAssetKind::Spl { .. }));
                assert_eq!((d.asset_index, d.amount), ([1, 0][i], [SUPPLY, DUST][i]));
                let note = scan_creation(
                    &plain, &market.address, [market.mint, Mint::SOL][i], &entry, leaf,
                ).expect("worker reads creation");
                let offset = 67 + 32 * i;
                assert_eq!(rev(&note.utxo_hash), create[offset..offset+32]);
                note
            };
            assert_ne!(note.nullifier, [0; 32]);
            assert!(spent_ids.insert(note.nullifier));
            let asset = if d.asset_index == 0 { [0; 32] } else { mint.to_bytes() };
            assert_eq!(note.utxo_hash, deposit_leaf(&asset, d.amount, entry.ring_data_hash, entry.owner_utxo));
            replay.append(&note.utxo_hash);
        }
        hex(&replay.root())
    };
    assert_eq!(scan_ix(&supply, None), doc["root"]);
    let mut buy = |index: u8, amount: u64| {
        let order = Order {
            side: SIDE_BUY, limit: 35_000_000, expiry: 9001,
            nonce: 800 + u64::from(index), pay: creator.address,
        };
        let entry = make(index, DepositAsset::Sol, amount, fe(900 + u64::from(index)), Some(order));
        let ix = deposit(&e, creator.solana, vec![entry]);
        (public_instruction(&ix), scan_ix(&ix, Some(order)))
    };
    let (buy1, root1) = buy(2, 400_000_000);
    let (buy2, root2) = buy(3, 100_000_000);
    // This distinct third order is simulated and then withheld before RPC
    // forwarding. Only the first two deposits can appear in the ledger.
    let (withheld, would_be_root) = buy(4, 200_000_000);
    assert_eq!((replay.leaves, spent_ids.len()), (5, 5));
    assert_ne!(root1, root2);
    assert_ne!(root2, would_be_root);
    let output = json!({
        "deposit": deposit_json, "buy1": buy1, "buy2": buy2,
        "root1": root1, "root2": root2, "withheld": withheld,
        "platform": hex(&platform.address.to_bytes()),
        "worker_address": hex(&worker.address.to_bytes()),
        "worker_wallet": hex(worker.solana.as_ref()),
    });
    let dest = PathBuf::from(std::env::var_os("GHOST_WORKER_FIXTURE").unwrap());
    assert!(!dest.exists());
    fs::write(dest, serde_json::to_vec(&output).unwrap()).unwrap();
}

// Public control only. The validator harness supplies the signed synthetic
// deposit. Use the same Node methods and first status poll as ghost-service.
// Deposit two is the uninterrupted control and must reach exact-byte finality.
#[test]
#[ignore]
fn lost_confirmation_sender() {
    let port: u16 = std::env::var("GHOST_TEST_RPC_PORT").unwrap().parse().unwrap();
    let mut node = Node::new(&format!("http://127.0.0.1:{port}"), 0);
    let mut raw = Vec::new();
    std::io::Read::read_to_end(&mut std::io::stdin(), &mut raw).unwrap();
    assert!((190..=4096).contains(&raw.len()));
    let _writer=delivery::start(&delivery::root());
    let height=std::env::var("GHOST_TEST_HEIGHT").unwrap().parse::<u64>().unwrap();
    let mut flight = node.hand_in_guarded(&raw,&env().app,9001,height).expect("synthetic transaction handoff");
    if std::env::var("GHOST_TEST_FINALIZE").as_deref()==Ok("1") {
        loop {
            if let Some(result)=node.look(&mut flight) {
                assert!(result.unwrap()>0);
                return;
            }
        }
    }
    let _ = node.look(&mut flight);
    panic!("worker received a confirmation response");
}
