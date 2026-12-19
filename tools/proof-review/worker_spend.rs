// Included in worker_fixture.rs. Only disposable wallets, ECHO assets and a
// loopback prover. The synthetic creator also signs as the fee payer, even
// where the owner's authorization uses the anonymous SPR circuit.
fn flow_buy(e: &Env, creator: &Wallet, m: &Market, expired: bool) -> Instruction {
    let order = Order {
        side: SIDE_BUY, limit: 1_000_000_000_000, expiry: if expired { 64 } else { 9001 },
        nonce: if expired { 903 } else { 901 }, pay: creator.address,
    };
    let blind = fe(if expired { 1_903 } else { 1_901 });
    let asset = RingAssetDeposit {
        asset: DepositAsset::Sol,
        amount: if expired { 100_000_000 } else { 100_000_000_000 },
        view_tag: fe(if expired { 2_904 } else { 2_901 }),
        encrypted: deposit_body(
            &creator.keys, &order.hash(), &m.address, [if expired { 102 } else { 101 }; 16], &order_body(&blind, &order),
        ),
        owner_utxo_hash: owner_utxo_hash(&m.address.owner_hash().unwrap(), &blind).unwrap(),
        ring_data_hash: order.hash(),
    };
    deposit(e, creator.solana, vec![asset])
}

// Keep the raw SPR proof until the SDK verifies its public input hash. This
// mirrors the anonymous branch of core.rs::prove_ring, which otherwise
// compresses the response immediately for the pool instruction.
fn flow_anonymous(
    creator: &Wallet, spent: &WalletUtxo, tree: &Tree, history: u64,
    tx: &SppProofInputs,
) -> TransactIxData {
    use spr_client::prover::verify_proof_statement;

    let shape = tx.check_shape().unwrap();
    assert_eq!((shape.n_inputs(), shape.n_outputs()), (1, 2));
    let spends = spend_proofs(std::slice::from_ref(spent), tree, history, tree.nf.root());
    let external = &tx.external_data;
    let mut witness = AnonymousRingEddsaProver {
        blinding_seed: tx.blinding_seed,
        output_tree_id: tx.output_tree_id,
        inputs: attach_input_proofs(tx.input_utxos.clone(), &spends, &[]).unwrap(),
        outputs: tx.output_utxos.clone(),
        external_data: external.clone(),
        public_transfers: tx.public_transfers().unwrap(),
        signer_pk_hashes: anonymous_signer_pk_hashes(tx, &creator.keys.signing_pubkey()).unwrap(),
        allow_dummy_inputs: true,
        owner: (&creator.keys.signing_key).into(),
        ring_program_id: Some(Address::new_from_array(RING)),
        shape: Shape::new(1, 2),
    }.build().unwrap();
    Keys(vec![&creator.key]).complete_inputs(&mut witness.inputs.transfer.inputs).unwrap();
    assert!(witness.default_owner_tag.is_none());
    assert_eq!(witness.private_tx_hash, tx.padding_independent_private_tx_hash().unwrap());
    assert!(witness.nullifiers.iter().copied().eq([spent.nullifier]));
    for (i, slot) in external.outputs.iter().enumerate() {
        assert_eq!(slot.utxo_hash, witness.output_hashes[i]);
    }

    let prover = ProverClient::new("http://127.0.0.1:3001".to_owned());
    let catalog = prover.check_proving_keys().expect("SPR proving key pins");
    assert!(catalog.keys.iter().any(|k| k.name == "transfer_eddsa_ring_1_2.key"));
    let raw = prover.prove(&witness.inputs).expect("anonymous ECHO proof");
    let (proof, bsb22_commitment) = ProofCompressed::try_from(raw).unwrap()
        .into_committed_transact_parts().unwrap();
    let circuit = CircuitId::AnonymousRingEddsa(
        1, 2, N_PUBLIC_SLOTS as u8,
        AnonymousRingEddsaProofData { bsb22_commitment, default_owner_tag: None },
    );
    let vk = circuit.verifying_key().expect("anonymous SPR verification key");
    let statement = witness.public_input_hash;
    verify_proof_statement(&raw, statement, vk).expect("anonymous proof for this spend");
    let mut changed = statement;
    changed[31] ^= 1;
    assert!(verify_proof_statement(&raw, changed, vk).is_err());
    let mut damaged = raw;
    damaged.c[63] ^= 1;
    assert!(verify_proof_statement(&damaged, statement, vk).is_err());
    TransactIxData {
        proof, circuit, expiry_unix_ts: external.expiry_unix_ts,
        private_tx_hash: witness.private_tx_hash,
        inputs: input_utxos_from_nullifiers(&witness.nullifiers, &witness.input_tree_indexes).unwrap(),
        tree_contexts: witness.tree_contexts,
        interface_transfers: external.interface_transfers.iter().map(|t| t.interface_transfer()).collect(),
        data_hash: external.data_hash, ring_data_hash: external.ring_data_hash,
        tx_viewing_pk: external.tx_viewing_pk, salt: external.salt,
        outputs: external.outputs.clone(), messages: external.messages.clone(),
    }
}

fn flow_sell(
    e: &Env, creator: &Wallet, m: &Market, bought: &WalletUtxo, t: &Tree, history: u64,
) -> Instruction {
    assert_eq!(bought.utxo.asset, m.mint);
    let amount = bought.utxo.amount / 2;
    assert!(amount > 0);
    let order = Order {
        side: SIDE_SELL, limit: 1, expiry: 9001, nonce: 902, pay: creator.address,
    };
    let key = market_key();
    let outs = [
        Out { to: &m.address, key: Some(&key), asset: m.mint, amount, order: Some(order) },
        Out {
            to: &creator.address, key: Some(&creator.key), asset: m.mint,
            amount: bought.utxo.amount - amount, order: None,
        },
    ];
    let built = ring_transaction(
        std::slice::from_ref(bought), &creator.solana,
        &Sender { address: &creator.address, viewing: &creator.keys },
        &outs, vec![fe(2_902), fe(2_903)], Shape::new(1, 2), fe(1_902), t.leaves,
    );
    let data = flow_anonymous(creator, bought, t, history, &built.proof_inputs);
    assert!(data.interface_transfers.is_empty());
    assert_eq!(data.outputs.len(), 2);
    let (change, terms) = scan(
        &creator.keys, &creator.address, Some(&creator.key), &[], &[m.mint], &data, 1, t.leaves + 1,
    ).expect("seller recovers ECHO change");
    assert!(terms.is_none());
    assert_eq!(amount + change.utxo.amount, bought.utxo.amount);
    plain_door(e, &creator.solana, vec![], &data)
}

fn flow_withdraw(
    e: &Env, creator: &Wallet, paid: &WalletUtxo, t: &Tree, history: u64,
) -> (Instruction, u64, Pubkey) {
    use spr_instruction::instruction::{
        RingTransact, TransactInterfaceTransferAccounts, TransactSolTransferAccounts,
    };
    assert_eq!(paid.utxo.asset, Mint::SOL);
    let amount = paid.utxo.amount / 2;
    assert!(amount >= 890_880);
    let recipient = wallet([96; 32]).solana;
    let mut tx = ConfidentialTransaction::new_compact_with_ring(
        vec![paid.clone()], Address::new_from_array(creator.solana.to_bytes()),
        Address::new_from_array(RING),
    ).unwrap().with_blinding_seed(tagged("worker exit seed", &[&paid.nullifier])).unwrap()
        .with_output_tree_id(0).unwrap();
    tx.withdraw_sol(amount, Address::new_from_array(recipient.to_bytes())).unwrap();
    tx.pad_utxos_with_empty_outputs(Shape::new(1, 2), &creator.address).unwrap();
    let vk = creator.keys.get_transaction_viewing_key(&paid.nullifier).unwrap();
    let tags = ViewTags(vec![tagged("worker exit tag", &[&paid.nullifier]), [0; 32]]);
    let mut prepared = OutputEncryption {
        sender: &creator.address, tx_viewing_key: &vk, encoder: &tags,
    }.encrypt(tx).unwrap();
    prepared.external_data.instruction_discriminator = tag::RING_TRANSACT;
    prepared.external_data.expiry_unix_ts = EXPIRY;
    let data = flow_anonymous(creator, paid, t, history, &prepared);
    assert_eq!((data.interface_transfers.len(), data.outputs.len()), (1, 1));
    let (change, terms) = scan(
        &creator.keys, &creator.address, Some(&creator.key), &[], &[Mint::SOL], &data, 0, t.leaves,
    ).expect("holder recovers shielded SOL change");
    assert!(terms.is_none());
    assert_eq!(amount + change.utxo.amount, paid.utxo.amount);
    let mut ix = RingTransact {
        payer: creator.solana, input_trees: vec![e.tree], output_tree: e.tree,
        ring_program_id: e.app, owner_signers: vec![], data: data.clone(),
        interface_transfer_accounts: vec![TransactInterfaceTransferAccounts::Sol(
            TransactSolTransferAccounts { recipient }
        )],
    }.instruction();
    assert_eq!((ix.program_id, ix.data[0]), (e.app, tag::RING_TRANSACT));
    ix.data.insert(0, 3);
    assert_eq!(TransactIxData::deserialize(&ix.data[2..]).unwrap(), data);
    (ix, amount, recipient)
}
