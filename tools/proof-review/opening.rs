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
    let funding = decode("deposit");
    assert_eq!(create[..3], [4, 44, 1]);
    assert_eq!(funding[..2], [2, tag::RING_DEPOSIT]);
    let tx = RingDepositIxData::deserialize(&funding[2..]).unwrap();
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
    let mut pool = EchoPool {
        prover: loopback(&[
            "transfer_ring_2_4.key", "transfer_ring_3_4.key",
            "transfer_eddsa_ring_1_2.key", "transfer_ring_1_2.key",
        ]),
        tree,
        history: 1,
        spent: HashSet::new(),
    };
    let transfer = pool.spend(&notes, &opening.built, None);
    assert_eq!(transfer.private_tx_hash, to_bytes(&opening.app.anchors[4]));
    assert!(matches!(transfer.circuit, CircuitId::ConfidentialRingEddsa(2, 4, _)));
    assert_eq!((transfer.inputs.len(), transfer.outputs.len()), (2, 2));
    let mut nullifiers = Vec::new();
    for input in &transfer.inputs {
        nullifiers.extend_from_slice(&input.nullifier_hash);
    }
    for (output, note) in transfer.outputs.iter().zip(&restored) {
        assert_eq!(output.utxo_hash, note.utxo_hash);
    }
    let bytes = transfer.serialize().unwrap();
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
    fs::write(dir.join("postroot"), pool.tree.root()).unwrap();
    echo_instruction(&dir, "host", &door);

    // Every subsequent order consumes the preceding payout in full.
    // The creator pays the test transaction fees, including the shielded legs.
    let mut state = row.after();
    let mut reserves = restored;
    let mut current_salt = salt;
    let mut key = secrets.keys[1];
    let mut previous = opening.app.successor;
    let mut payout: Option<WalletUtxo> = None;
    const BASE_PAID: u64 = 12_779_853_379_885;
    const SOL_PAID: u64 = 376_359_999;
    assert_eq!((pool.tree.leaves, pool.history), (4, 2));
    for (i, (side, limit, expiry, amount)) in [
        (SIDE_BUY, 31_299_264, 172, 400_000_000),
        (SIDE_SELL, 29_449_477, 212, BASE_PAID),
        (SIDE_BUY, 1, 240, SOL_PAID),
    ].into_iter().enumerate() {
        let terms = Order { side, limit, expiry, nonce: 300 + i as u64, pay: creator.address };
        let (order, spent) = if i == 0 {
            pool.fund(&creator, &service, &market, terms, amount)
        } else {
            let from = payout.take().expect("prior fill output");
            assert_eq!(from.utxo.amount, amount);
            assert_eq!(from.utxo.asset, if side == SIDE_SELL { market.mint } else { Mint::SOL });
            pool.place(&creator, &service, &market, terms, &from)
        };
        assert_eq!(spent.utxo.amount, amount);
        let order_root = pool.tree.root();
        let first = pool.tree.leaves;
        let (case, host) = if i < 2 {
            let window = [expiry - 32, expiry];
            let fill = trade_row(&state, 300, &terms, amount, window).unwrap();
            assert_eq!((price_of(&fill), fill.change, fill.phase), (limit, 0, [CURVE, CURVE]));
            let expected = if side == SIDE_BUY {
                assert_eq!(fill.delta, [BASE_PAID, 12_000_000, BASE_PAID, 3_600_000]);
                [SUPPLY - BASE_PAID, 388_000_000, 8_400_000, 3_600_000]
            } else {
                assert_eq!(fill.delta, [SOL_PAID, 11_640_000, 387_999_999, 3_492_000]);
                [SUPPLY, 1, 16_548_000, 7_092_000]
            };
            assert_eq!(fill.new, expected);
            let n = 100 + i as u64 * 10;
            let secrets = Secrets {
                salt: [current_salt, f(n)],
                keys: [key, next_pool_key(key)],
                tags: [fe(n + 1), fe(n + 2), fe(n + 3)],
                seed: fe(n + 4),
            };
            let secret = field(&spent.utxo.blinding);
            reserves.push(spent);
            let op = build(&fill, config, &reserves, &market, payer, &service.keys, None, &secrets, first);
            relation(&op.app);
            assert_eq!(op.app.prior, previous);
            let tx = pool.spend(&reserves, &op.built, None);
            assert_eq!(tx.private_tx_hash, to_bytes(&op.app.anchors[4]));
            assert!(matches!(tx.circuit, CircuitId::ConfidentialRingEddsa(3, 4, _)));
            assert_eq!((tx.inputs.len(), tx.outputs.len()), (3, 3));
            let public = statement(&op.app);
            key = secrets.keys[1];
            let (balances, recovered_salt, next) = reopen(&public, key, &market, first).unwrap();
            assert_eq!((balances, recovered_salt), (expected, secrets.salt[1]));
            assert_eq!(next.len(), 2);
            for (note, output) in next.iter().zip(&tx.outputs) {
                assert_eq!(note.utxo_hash, output.utxo_hash);
            }
            let asset = if side == SIDE_BUY { market.mint } else { Mint::SOL };
            let mut paid = paid_notes(
                &public[AT_RESULT * 32..], &tx.private_tx_hash, secret, &creator,
                asset, &[tx.outputs[2].utxo_hash], first + 2,
            ).unwrap();
            assert_eq!(paid.len(), 1);
            let received = paid.pop().unwrap();
            assert_eq!(received.utxo.amount, fill.delta[0]);
            echo_wallet_scan(&creator, &tx, 2, &received);
            payout = Some(received);
            reserves = next;
            current_salt = recovered_salt;
            previous = op.app.successor;
            state = fill.after();
            let host = market_door_with(
                &e, address, payer, &fresh_of(&public),
                &payload(&[0; PROOF_BYTES], &tx.serialize().unwrap()),
                &door_accounts(&e, payer, address, &tx),
            );
            (Case {
                name: "market", folder: "circuit", expected: public,
                json: op.app.to_json().unwrap(),
            }, host)
        } else {
            assert!(trade_row(&state, 300, &terms, amount, [220, expiry]).is_none());
            let refund = refund_of(
                &terms, &spent, &market, &service, None, expiry + 1, payer, fe(137), first,
            );
            refund_relation(&refund.app);
            let tx = pool.spend(std::slice::from_ref(&spent), &refund.built, None);
            assert!(matches!(tx.circuit, CircuitId::ConfidentialRingEddsa(1, 2, _)));
            assert_eq!((tx.inputs.len(), tx.outputs.len()), (1, 1));
            assert_eq!(tx.private_tx_hash, to_bytes(&refund.app.private_tx_hash));
            let result = le(refund.app.result);
            let returned = refunded_note(
                &result, &tx.private_tx_hash, field(&spent.utxo.blinding), &creator,
                Mint::SOL, SOL_PAID, &tx.outputs[0].utxo_hash, first,
            ).unwrap();
            echo_wallet_scan(&creator, &tx, 0, &returned);
            assert_eq!(returned.utxo.amount + reserves[1].utxo.amount, 400_000_000 + DUST);
            let host = refund_door_with(
                &e, payer, &market.base, refund.not_before, &result,
                &payload(&[0; PROOF_BYTES], &tx.serialize().unwrap()),
                &door_accounts(&e, payer, address, &tx),
            );
            (Case {
                name: "refund", folder: "refund", expected: refund_statement(&refund.app),
                json: refund.app.to_json().unwrap(),
            }, host)
        };
        assert_eq!(order.program_id, e.app);
        assert_eq!(host.program_id, e.app);
        prove_cases([case]);
        let out = dir.parent().unwrap().join((i + 1).to_string());
        echo_instruction(&out, "order", &order);
        echo_instruction(&out, "host", &host);
        fs::write(out.join("order_root"), order_root).unwrap();
        fs::write(out.join("postroot"), pool.tree.root()).unwrap();
    }
    assert_eq!(state.version, 3);
    assert_eq!((pool.tree.leaves, pool.history, pool.spent.len()), (14, 8, 11));
}

fn echo_instruction(dir: &Path, label: &str, ix: &Instruction) {
    let mut accounts = Vec::new();
    for meta in &ix.accounts {
        accounts.extend_from_slice(&meta.pubkey.to_bytes());
        accounts.push(u8::from(meta.is_signer));
        accounts.push(u8::from(meta.is_writable));
    }
    fs::write(dir.join(format!("{label}_data")), &ix.data).unwrap();
    fs::write(dir.join(format!("{label}_accounts")), accounts).unwrap();
}

fn echo_wallet_scan(maker: &Wallet, tx: &TransactIxData, slot: usize, note: &WalletUtxo) {
    let (found, terms) = scan(
        &maker.keys, &maker.address, Some(&maker.key), &[], &[note.utxo.asset],
        tx, slot, note.leaf_index,
    ).expect("wallet sees the same note as the proved result");
    assert!(terms.is_none());
    assert_eq!(found.nullifier, note.nullifier);
}

struct EchoPool {
    prover: ProverClient,
    tree: Tree,
    history: u64,
    spent: HashSet<[u8; 32]>,
}

impl EchoPool {
    fn fund(&mut self, maker: &Wallet, service: &Wallet, market: &Market,
            order: Order, amount: u64) -> (Instruction, WalletUtxo) {
        let blinding = fe(123);
        let encrypted = deposit_body(
            &maker.keys, &order.hash(), &market.address, [42; 16],
            &order_body(&blinding, &order),
        );
        let entry = RingAssetDeposit {
            asset: DepositAsset::Sol, view_tag: fe(124), amount, encrypted,
            owner_utxo_hash: owner_utxo_hash(&market.address.owner_hash().unwrap(), &blinding).unwrap(),
            ring_data_hash: order.hash(),
        };
        let ix = deposit(&env(), maker.solana, vec![entry]);
        assert_eq!(ix.data[..2], [2, tag::RING_DEPOSIT]);
        let tx = RingDepositIxData::deserialize(&ix.data[2..]).unwrap();
        assert_eq!((tx.assets.len(), tx.deposits.len()), (1, 1));
        assert!(matches!(tx.assets[0], DepositAssetKind::Sol));
        let d = &tx.deposits[0];
        assert_eq!((d.asset_index, d.amount), (0, amount));
        let entry = Entry {
            amount, ring_data_hash: &d.ring_data_hash,
            owner_utxo: &d.owner_utxo_hash, body: &d.encrypted,
        };
        let body = open_entry(&service.keys, &entry).unwrap();
        let (note, decoded) = scan_deposit(
            &body, &market.address, Mint::SOL, &entry, self.tree.leaves,
        ).unwrap();
        assert_eq!(decoded, order);
        assert_eq!(note.utxo_hash, deposit_leaf(&[0; 32], amount, &d.ring_data_hash, &d.owner_utxo_hash));
        self.tree.append(&note.utxo_hash);
        self.history += 1;
        (ix, note)
    }

    fn place(&mut self, maker: &Wallet, service: &Wallet, market: &Market,
             order: Order, funding: &WalletUtxo) -> (Instruction, WalletUtxo) {
        let at = self.tree.leaves;
        let inputs = std::slice::from_ref(funding);
        let key = market_key();
        let built = ring_transaction(
            inputs, &maker.solana, &Sender { address: &maker.address, viewing: &maker.keys },
            &[Out {
                to: &market.address, key: Some(&key), asset: funding.utxo.asset,
                amount: funding.utxo.amount, order: Some(order),
            }],
            vec![fe(200 + at)], Shape::new(1, 2), fe(220 + at), at,
        );
        let tx = self.spend(inputs, &built, Some(maker));
        assert!(matches!(tx.circuit, CircuitId::AnonymousRingEddsa(1, 2, _, _)));
        assert_eq!((tx.inputs.len(), tx.outputs.len()), (1, 1));
        let (note, decoded) = scan(
            &service.keys, &market.address, Some(&key), &[maker.address],
            &[funding.utxo.asset], &tx, 0, at,
        ).unwrap();
        assert_eq!(decoded, Some(order));
        assert_eq!(note.nullifier, built.opened[0].nullifier);
        (plain_door(&env(), &maker.solana, vec![], &tx), note)
    }

    // Keep the uncompressed SPR proof until it has been checked against the
    // locally derived public input. The identical proof goes into the handoff.
    fn spend(&mut self, notes: &[WalletUtxo], built: &Built, hidden: Option<&Wallet>) -> TransactIxData {
        let spends = spend_proofs(notes, &self.tree, self.history, self.tree.nf.root());
        let tx = &built.proof_inputs;
        let shape = tx.check_shape().unwrap();
        let shape = Shape::new(shape.n_inputs(), shape.n_outputs());
        let (ni, no, slots) = (
            shape.n_inputs() as u8, shape.n_outputs() as u8, N_PUBLIC_SLOTS as u8,
        );
        let inputs = attach_input_proofs(tx.input_utxos.clone(), &spends, &[]).unwrap();
        let ring_program_id = Some(Address::new_from_array(RING));
        let (raw, proof, circuit, hash, statement, nullifiers, indexes, contexts) = match hidden {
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
                }.build().unwrap();
                Keys(vec![&market_key()]).complete_inputs(&mut witness.inputs.inputs).unwrap();
                let raw = self.prover.prove_transfer_ring(&witness.inputs).unwrap();
                let proof = ProofCompressed::try_from(raw).unwrap().to_transact_proof();
                (
                    raw, proof, CircuitId::ConfidentialRingEddsa(ni, no, slots),
                    witness.private_tx_hash, witness.public_input_hash, witness.nullifiers,
                    witness.input_tree_indexes, witness.tree_contexts,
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
                    signer_pk_hashes: anonymous_signer_pk_hashes(tx, &maker.keys.signing_pubkey()).unwrap(),
                    allow_dummy_inputs: true,
                    owner: (&maker.keys.signing_key).into(),
                    ring_program_id,
                    shape,
                }.build().unwrap();
                Keys(vec![&maker.key]).complete_inputs(&mut witness.inputs.transfer.inputs).unwrap();
                assert!(witness.default_owner_tag.is_none());
                let raw = self.prover.prove(&witness.inputs).unwrap();
                let (proof, commitment) = ProofCompressed::try_from(raw).unwrap()
                    .into_committed_transact_parts().unwrap();
                let circuit = CircuitId::AnonymousRingEddsa(
                    ni, no, slots, AnonymousRingEddsaProofData {
                        bsb22_commitment: commitment, default_owner_tag: None,
                    },
                );
                (
                    raw, proof, circuit, witness.private_tx_hash, witness.public_input_hash,
                    witness.nullifiers, witness.input_tree_indexes, witness.tree_contexts,
                )
            }
        };
        let vk = circuit.verifying_key().expect("pinned SPR key");
        verify_proof_statement(&raw, statement, vk).expect("ECHO SPR proof");
        let mut changed = statement;
        changed[31] ^= 1;
        assert!(verify_proof_statement(&raw, changed, vk).is_err());
        let external = &tx.external_data;
        let data = TransactIxData {
            proof, circuit, private_tx_hash: hash, tree_contexts: contexts,
            inputs: input_utxos_from_nullifiers(&nullifiers, &indexes).unwrap(),
            expiry_unix_ts: external.expiry_unix_ts,
            interface_transfers: external.interface_transfers.iter().map(|t| t.interface_transfer()).collect(),
            data_hash: external.data_hash, ring_data_hash: external.ring_data_hash,
            tx_viewing_pk: external.tx_viewing_pk, salt: external.salt,
            outputs: external.outputs.clone(), messages: external.messages.clone(),
        };
        assert_eq!(TransactIxData::deserialize(&data.serialize().unwrap()).unwrap(), data);
        assert_eq!(data.private_tx_hash, built.hash);
        assert_eq!(data.expiry_unix_ts, EXPIRY);
        assert!(data.interface_transfers.is_empty());
        assert_eq!(data.tree_contexts.len(), 1);
        assert_eq!(u64::from(data.tree_contexts[0].utxo_tree_root_index), self.history);
        assert_eq!(data.tree_contexts[0].nullifier_tree_root_index, 0);
        assert_eq!(data.inputs.len(), notes.len());
        assert_eq!(data.outputs.len(), built.opened.len());
        for (input, note) in data.inputs.iter().zip(notes) {
            assert_eq!(input.tree_index, 0);
            assert_eq!(input.nullifier_hash, note.nullifier);
            assert!(self.spent.insert(note.nullifier));
        }
        for (output, note) in data.outputs.iter().zip(&built.opened) {
            assert_eq!(output.utxo_hash, note.utxo_hash);
            assert_eq!(note.leaf_index, self.tree.leaves);
            self.tree.append(&output.utxo_hash);
        }
        // Each transaction with outputs must land in a distinct slot.
        self.history += 1;
        data
    }
}
