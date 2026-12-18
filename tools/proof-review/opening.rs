// Included in the disposable fresh.rs test only. The creator and scanner
// are the public ECHO fixtures. No wallet or remote prover is accepted.
#[test]
#[ignore = "requires an isolated loopback prover and synthetic creation fixture"]
fn echo_opening() {
    use base64::{Engine as _, engine::general_purpose::STANDARD};
    let read = |key| -> serde_json::Value {
        let path = PathBuf::from(std::env::var_os(key).unwrap());
        serde_json::from_slice(&fs::read(path).unwrap()).unwrap()
    };
    let doc = read("GHOST_FIXTURE_CREATION");
    let release = read("GHOST_FIXTURE_CONSTANTS");
    let e = env();
    assert_eq!(
        e.app.to_string(),
        "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp"
    );
    assert_eq!(release["program"], e.app.to_string());
    let creator = wallet([43; 32]);
    let service = wallet([47; 32]);
    let mint: Pubkey = doc["mint"].as_str().unwrap().parse().unwrap();
    let market = market_at(&mint.to_bytes(), &service.address, 2);
    assert_eq!(doc["market"], market.solana.to_string());
    let mut platform = unhex32(release["platform"].as_str().unwrap()).unwrap();
    platform.reverse();
    let config = config_of(
        &market,
        300,
        field(&creator.address.owner_hash().unwrap()),
        field(&platform),
    );
    let decode = |key: &str| {
        assert_eq!(doc[key]["program"], e.app.to_string());
        STANDARD.decode(doc[key]["data"].as_str().unwrap()).unwrap()
    };
    let create = decode("create");
    let deposit = decode("deposit");
    assert_eq!(create[..3], [4, 44, 1]);
    assert_eq!(deposit[..2], [2, tag::RING_DEPOSIT]);
    let tx = RingDepositIxData::deserialize(&deposit[2..]).unwrap();
    assert_eq!((tx.assets.len(), tx.deposits.len()), (2, 2));
    let mut tree = Tree::new();
    let mut notes = Vec::new();
    for (i, d) in tx.deposits.iter().enumerate() {
        assert_eq!(d.asset_index, [1, 0][i]);
        assert_eq!(d.amount, [SUPPLY, DUST][i]);
        let entry = Entry {
            amount: d.amount,
            ring_data_hash: &d.ring_data_hash,
            owner_utxo: &d.owner_utxo_hash,
            body: &d.encrypted,
        };
        let body = open_entry(&service.keys, &entry).expect("creation note");
        let note = scan_creation(
            &body,
            &market.address,
            [market.mint, Mint::SOL][i],
            &entry,
            i as u64,
        )
        .expect("creation commitment");
        let offset = 67 + 32 * i;
        assert_eq!(rev(&note.utxo_hash), create[offset..offset + 32]);
        tree.append(&note.utxo_hash);
        notes.push(note);
    }
    let prior = tree.root();
    assert_eq!(hex(&prior), doc["root"]);
    let secrets = Secrets {
        salt: [f(0), f(20)],
        keys: [f(0), f(21)],
        tags: [fe(22), fe(23), fe(24)],
        seed: fe(25),
    };
    let row = open_row(300, [100, 132]);
    let opening = build(
        &row,
        config,
        &notes,
        &market,
        &creator.solana,
        &service.keys,
        None,
        &secrets,
        tree.leaves,
    );
    relation(&opening.app);
    assert_eq!(le(opening.app.prior), create[35..67]);
    let public = statement(&opening.app);
    let (balances, salt, restored) =
        reopen(&public, secrets.keys[1], &market, tree.leaves).unwrap();
    assert_eq!((balances, salt), (row.new, secrets.salt[1]));
    assert_eq!(restored.len(), 2);

    // Both deposits landed together. This tree has two leaves but just one
    // root update. Use the same proof and serialization path as the service.
    let spends = spend_proofs(&notes, &tree, 1, tree.nf.root());
    let transfer = prove_ring(
        &loopback(&["transfer_ring_2_4.key"]),
        &opening.built.proof_inputs,
        &spends,
        None,
        &Keys(vec![&market_key()]),
    );
    assert_eq!(transfer.private_tx_hash, opening.built.hash);
    assert_eq!(transfer.private_tx_hash, to_bytes(&opening.app.anchors[4]));
    assert_eq!(transfer.expiry_unix_ts, EXPIRY);
    assert!(transfer.interface_transfers.is_empty());
    assert!(matches!(
        transfer.circuit,
        CircuitId::ConfidentialRingEddsa(2, 4, _)
    ));
    assert_eq!(transfer.tree_contexts.len(), 1);
    assert_eq!(transfer.tree_contexts[0].utxo_tree_root_index, 1);
    assert_eq!(transfer.tree_contexts[0].nullifier_tree_root_index, 0);
    assert_eq!((transfer.inputs.len(), transfer.outputs.len()), (2, 2));
    let mut nullifiers = Vec::new();
    for (i, input) in transfer.inputs.iter().enumerate() {
        assert_eq!(input.tree_index, 0);
        assert_eq!(input.nullifier_hash, notes[i].nullifier);
        nullifiers.extend_from_slice(&input.nullifier_hash);
    }
    assert_ne!(notes[0].nullifier, notes[1].nullifier);
    for (output, note) in transfer.outputs.iter().zip(restored) {
        assert_eq!(output.utxo_hash, note.utxo_hash);
        assert_eq!(note.leaf_index, tree.leaves);
        tree.append(&output.utxo_hash);
    }
    let bytes = transfer.serialize().unwrap();
    assert_eq!(TransactIxData::deserialize(&bytes).unwrap(), transfer);
    // Let the independent ledger client check its exact instruction layout
    // against the host builder before inserting the Xark proof.
    let payer = &creator.solana;
    let address = &market.solana;
    let door = market_door_with(
        &e,
        address,
        payer,
        &fresh_of(&public),
        &payload(&[0; PROOF_BYTES], &bytes),
        &door_accounts(&e, payer, address, &transfer),
    );
    assert_eq!(door.program_id, e.app);
    assert_eq!(door.accounts.len(), 10);
    let mut accounts = Vec::new();
    for meta in door.accounts {
        accounts.extend_from_slice(&meta.pubkey.to_bytes());
        accounts.push(u8::from(meta.is_signer));
        accounts.push(u8::from(meta.is_writable));
    }
    prove_cases([Case {
        name: "market",
        folder: "circuit",
        expected: public,
        json: opening.app.to_json().unwrap(),
    }]);
    let dir = PathBuf::from(std::env::var_os("GHOST_SYNTHETIC_TMP").unwrap()).join("0");
    fs::write(dir.join("transfer"), bytes).unwrap();
    fs::write(dir.join("nullifiers"), nullifiers).unwrap();
    fs::write(dir.join("preroot"), prior).unwrap();
    fs::write(dir.join("postroot"), tree.root()).unwrap();
    fs::write(dir.join("host_data"), door.data).unwrap();
    fs::write(dir.join("host_accounts"), accounts).unwrap();
}
