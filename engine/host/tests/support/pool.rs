// Each callback receives the exact statement and witness for a transaction
// whose pool proof and private transaction hash were checked immediately above.
// Both the pool-only and the joint proof tests share these synthetic flows.
use spr_client::prover::verify_proof_statement;

fn loopback(keys: &[&str]) -> ProverClient {
    // The pinned SDK disables environment proxies and redirects. Ignore any
    // configured prover URL. Only synthetic witness data is used.
    let prover = ProverClient::new("http://127.0.0.1:3001".to_owned());
    let catalog = prover.check_proving_keys().expect("SPR proving key pins");
    for name in keys {
        assert!(
            catalog.keys.iter().any(|k| k.name == *name),
            "missing {name}"
        );
    }
    prover
}

// Mirror the two branches of prove_ring so the raw proof and locally derived
// statement remain available for independent checks before submission. The
// tree holds synthetic leaves only, with an empty nullifier tree. Track spends
// in the fixture separately, as no on-chain queue is running.
struct Pool {
    prover: ProverClient,
    tree: Tree,
    spent: HashSet<[u8; 32]>,
}

impl Pool {
    fn new(keys: &[&str]) -> Self {
        Self {
            prover: loopback(keys),
            tree: Tree::new(),
            spent: HashSet::new(),
        }
    }

    fn prove(&mut self, notes: &[WalletUtxo], built: &Built, hidden: Option<&Wallet>) {
        let spends = spend_proofs(notes, &self.tree, self.tree.leaves, self.tree.nf.root());
        let tx = &built.proof_inputs;
        let shape = tx.check_shape().unwrap();
        let shape = Shape::new(shape.n_inputs(), shape.n_outputs());
        let (ni, no, slots) = (
            shape.n_inputs() as u8,
            shape.n_outputs() as u8,
            N_PUBLIC_SLOTS as u8,
        );
        let inputs = attach_input_proofs(tx.input_utxos.clone(), &spends, &[]).unwrap();
        let ring_program_id = Some(Address::new_from_array(RING));
        let start = std::time::Instant::now();
        let (proof, circuit, hash, statement, nullifiers, outputs) = match hidden {
            None => {
                let mut witness = RingTransferProver {
                    blinding_seed: tx.blinding_seed,
                    output_tree_id: tx.output_tree_id,
                    inputs,
                    outputs: tx.output_utxos.clone(),
                    external_data: tx.external_data.clone(),
                    public_transfers: tx.public_transfers().unwrap(),
                    signer_pk_hashes: tx.signer_pk_hashes(shape.signer_width()).unwrap(),
                    allow_dummy_inputs: true,
                    ring_program_id,
                    shape,
                }
                .build()
                .unwrap();
                Keys(vec![&market_key()])
                    .complete_inputs(&mut witness.inputs.inputs)
                    .unwrap();
                let proof = self
                    .prover
                    .prove_transfer_ring(&witness.inputs)
                    .expect("SPR market proof");
                let circuit = CircuitId::ConfidentialRingEddsa(ni, no, slots);
                (
                    proof,
                    circuit,
                    witness.private_tx_hash,
                    witness.public_input_hash,
                    witness.nullifiers,
                    witness.output_hashes,
                )
            }
            Some(maker) => {
                let mut witness = AnonymousRingEddsaProver {
                    blinding_seed: tx.blinding_seed,
                    output_tree_id: tx.output_tree_id,
                    inputs,
                    outputs: tx.output_utxos.clone(),
                    external_data: tx.external_data.clone(),
                    public_transfers: tx.public_transfers().unwrap(),
                    signer_pk_hashes: anonymous_signer_pk_hashes(tx, &maker.keys.signing_pubkey())
                        .unwrap(),
                    allow_dummy_inputs: true,
                    owner: (&maker.keys.signing_key).into(),
                    ring_program_id,
                    shape,
                }
                .build()
                .unwrap();
                Keys(vec![&maker.key])
                    .complete_inputs(&mut witness.inputs.transfer.inputs)
                    .unwrap();
                assert!(witness.default_owner_tag.is_none());
                let proof = self
                    .prover
                    .prove(&witness.inputs)
                    .expect("SPR anonymous proof");
                let (_, commitment) = ProofCompressed::try_from(proof)
                    .unwrap()
                    .into_committed_transact_parts()
                    .unwrap();
                let circuit = CircuitId::AnonymousRingEddsa(
                    ni,
                    no,
                    slots,
                    AnonymousRingEddsaProofData {
                        bsb22_commitment: commitment,
                        default_owner_tag: None,
                    },
                );
                (
                    proof,
                    circuit,
                    witness.private_tx_hash,
                    witness.public_input_hash,
                    witness.nullifiers,
                    witness.output_hashes,
                )
            }
        };
        assert_eq!(hash, built.hash);
        assert!(
            nullifiers
                .iter()
                .copied()
                .eq(notes.iter().map(|n| n.nullifier))
        );
        let vk = circuit.verifying_key().expect("SPR ring verification key");
        verify_proof_statement(&proof, statement, vk).expect("valid SPR proof");
        let mut changed = statement;
        changed[31] ^= 1;
        assert!(verify_proof_statement(&proof, changed, vk).is_err());
        let mut damaged = proof;
        damaged.c[63] ^= 1;
        assert!(verify_proof_statement(&damaged, statement, vk).is_err());
        for nullifier in nullifiers {
            assert!(
                self.spent.insert(nullifier),
                "fixture attempted a repeat spend"
            );
        }
        for (i, note) in built.opened.iter().enumerate() {
            assert_eq!(outputs[i], note.utxo_hash);
            assert_eq!(note.leaf_index, self.tree.leaves);
            self.tree.append(&outputs[i]);
        }
        let rail = if hidden.is_some() {
            "transfer_eddsa_ring"
        } else {
            "transfer_ring"
        };
        eprintln!(
            "{rail}_{ni}_{no} verified and both negative checks passed in {:.2?}",
            start.elapsed()
        );
    }
}

fn refund_flow(mut checked: impl FnMut(Vec<u8>, String)) {
    let mut pool = Pool::new(&["transfer_ring_1_2.key"]);
    let maker = wallet([11; 32]);
    let service = wallet([22; 32]);
    let payer = wallet([33; 32]);
    let market = market_at(&[44; 32], &service.address, 7);
    let order = Order {
        side: SIDE_BUY,
        limit: 12_000_000,
        expiry: 100,
        nonce: 17,
        pay: maker.address,
    };
    let amount = 5_000_001;
    let spent = note(
        &market.address,
        Some(&market_key()),
        Mint::SOL,
        amount,
        0,
        fe(101),
        Some(&order),
    );
    pool.tree.append(&spent.utxo_hash);
    let first = pool.tree.leaves;
    let refund = refund_of(
        &order,
        &spent,
        &market,
        &maker,
        Some(&maker.key),
        order.expiry + 1,
        &payer.solana,
        fe(203),
        first,
    );
    refund_relation(&refund.app);
    assert_eq!(refund.built.hash, to_bytes(&refund.app.private_tx_hash));
    pool.prove(std::slice::from_ref(&spent), &refund.built, None);
    checked(refund_statement(&refund.app), refund.app.to_json().unwrap());
    let output = &refund.built.opened[0];
    let returned = refunded_note(
        &le(refund.app.result),
        &refund.built.hash,
        field(&spent.utxo.blinding),
        &maker,
        Mint::SOL,
        amount,
        &output.utxo_hash,
        first,
    )
    .expect("maker recovers the full refund from the proved output");
    assert_eq!(returned.nullifier, output.nullifier);
}

fn market_flow(mut checked: impl FnMut(Vec<u8>, String)) {
    let mut pool = Pool::new(&[
        "transfer_ring_2_4.key",
        "transfer_ring_3_4.key",
        "transfer_eddsa_ring_1_2.key",
    ]);
    let maker = wallet([51; 32]);
    let master = tagged("offline pool proof test", &[]);
    let service = wallet(service_identity(&master));
    let creator = wallet([53; 32]);
    let platform = wallet([54; 32]);
    let market = market_at(&[55; 32], &service.address, 2);
    let at = market.solana.to_bytes();
    let bps = 300;
    let config = config_of(
        &market,
        bps,
        field(&creator.address.owner_hash().unwrap()),
        field(&platform.address.owner_hash().unwrap()),
    );
    let key = market_key();
    let mut notes = vec![
        note(
            &market.address,
            Some(&key),
            market.mint,
            SUPPLY,
            0,
            fe(1),
            None,
        ),
        note(&market.address, Some(&key), Mint::SOL, DUST, 1, fe(2), None),
    ];
    let mut funding = note(
        &maker.address,
        Some(&maker.key),
        Mint::SOL,
        100_000_000_000,
        2,
        fe(3),
        None,
    );
    for n in notes.iter().chain([&funding]) {
        pool.tree.append(&n.utxo_hash);
    }
    let mut state = State {
        x: [0; 4],
        phase: CURVE,
        version: 0,
    };
    let mut prior = creation_state_hash(config);
    let mut salt = f(0);
    let mut pool_key = f(0);
    for step in 0u64..5 {
        let slot = 100 + 40 * step;
        let window = [slot, slot + 32];
        let (row, payee) = match step {
            0 => (open_row(bps, window), None),
            1 | 2 => {
                // A shielded buy graduates the market. Spend its actual
                // recovered token output as the next anonymous sell order.
                let side = if step == 1 { SIDE_BUY } else { SIDE_SELL };
                let amount = funding.utxo.amount;
                let asset = funding.utxo.asset;
                let mut order = any_order(side, &maker.address);
                order.expiry = window[1];
                order.nonce = 300 + step;
                order.limit = price_of(&trade_row(&state, bps, &order, amount, window).unwrap());
                let placed = ring_transaction(
                    std::slice::from_ref(&funding),
                    &service.solana,
                    &Sender {
                        address: &maker.address,
                        viewing: &maker.keys,
                    },
                    &[Out {
                        to: &market.address,
                        key: Some(&key),
                        asset,
                        amount,
                        order: Some(order),
                    }],
                    vec![fe(20 + step)],
                    Shape::new(1, 2),
                    fe(30 + step),
                    pool.tree.leaves,
                );
                pool.prove(std::slice::from_ref(&funding), &placed, Some(&maker));
                notes.push(placed.opened[0].clone());
                (
                    trade_row(&state, bps, &order, amount, window).unwrap(),
                    None,
                )
            }
            3 => (
                claim_row(&state, bps, false, window).unwrap(),
                Some(&creator),
            ),
            4 => (
                claim_row(&state, bps, true, window).unwrap(),
                Some(&platform),
            ),
            _ => unreachable!(),
        };
        let subject = notes.get(2).map_or(fe(step), |n| n.utxo_hash);
        let secrets = Secrets {
            salt: [salt, service_salt(&master, &at, step + 1)],
            keys: [pool_key, service_pool_key(&master, &at, step + 1)],
            tags: std::array::from_fn(|i| service_tag(&master, &at, step, i as u8)),
            seed: service_seed(&master, &at, step, slot, &subject),
        };
        let first = pool.tree.leaves;
        let op = build(
            &row,
            config,
            &notes,
            &market,
            &service.solana,
            &service.keys,
            payee.map(|w| &w.address),
            &secrets,
            first,
        );
        relation(&op.app);
        assert!(op.app.prior == prior);
        assert_eq!(op.built.hash, to_bytes(&op.app.anchors[4]));
        pool.prove(&notes, &op.built, None);
        prior = op.app.successor;
        pool_key = secrets.keys[1];
        state = row.after();
        let public = statement(&op.app);
        checked(public.clone(), op.app.to_json().unwrap());
        let (restored, next_salt, reserves) = reopen(&public, pool_key, &market, first).unwrap();
        assert_eq!(restored, state.x);
        if step > 0 {
            let (secret, recipient, asset, expected) = match payee {
                Some(w) => (pool_key, w, Mint::SOL, row.amount),
                None => (
                    field(&notes[2].utxo.blinding),
                    &maker,
                    if step == 1 { market.mint } else { Mint::SOL },
                    row.delta[0],
                ),
            };
            let outputs = op.built.opened[2..]
                .iter()
                .map(|n| n.utxo_hash)
                .collect::<Vec<_>>();
            let paid = paid_notes(
                &public[AT_RESULT * 32..],
                &op.built.hash,
                secret,
                recipient,
                asset,
                &outputs,
                first + 2,
            )
            .unwrap();
            assert_eq!(paid[0].utxo.amount, expected);
            if step == 1 {
                assert_eq!(row.phase, [CURVE, POOL]);
                assert!(row.change > 0);
                assert_eq!(paid[1].utxo.amount, row.change);
                funding = paid[0].clone();
            }
        }
        salt = next_salt;
        notes = reserves;
    }
    assert_eq!(state.x[2..], [0, 0]);
}
