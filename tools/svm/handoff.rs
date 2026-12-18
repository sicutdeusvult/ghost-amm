// Compiled only inside the isolated test profile created by check_handoff.py.
#[test]
#[ignore = "read synthetic wallet data in the VM program domain"]
fn sdk_order_handoff() {
    // The paths are mutually exclusive. Start each from exactly the same seven leaves.
    for settle in [false, true] {
        replay_fixture(settle);
    }
}

fn replay_fixture(settle: bool) {
    use base64::{Engine as _, engine::general_purpose::STANDARD};
    let root = PathBuf::from(std::env::var_os("GHOST_FIXTURE_PATH").unwrap());
    let read = |file: &str| {
        let path = root.join(file);
        assert!(fs::metadata(&path).unwrap().len() <= 16_384);
        fs::read(path).unwrap()
    };
    let legs: Vec<serde_json::Value> = serde_json::from_slice(&read("orders.json")).unwrap();
    let roots: Vec<String> = serde_json::from_slice(&read("roots.json")).unwrap();
    let frames = read("proofs.bin");
    let mut remaining = frames.as_slice();
    let mut tree = Tree::new();
    let (maker, mint, service, other) = (
        wallet([43; 32]),
        wallet([44; 32]),
        wallet([47; 32]),
        wallet([48; 32]),
    );
    let market = market_at(&mint.solana.to_bytes(), &service.address, 2);
    let assets = [Mint::SOL, market.mint];
    let mut orders = Vec::new();
    let mut spent = HashSet::new();
    assert_eq!(legs.len(), 5);
    assert_eq!(roots.len(), 5);
    assert_eq!(
        env().app.to_string(),
        "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp"
    );
    for (i, leg) in legs.iter().enumerate() {
        assert_eq!(leg["programId"], env().app.to_string());
        let bytes = STANDARD.decode(leg["data"].as_str().unwrap()).unwrap();
        if i == 0 || i == 3 {
            assert_eq!(bytes[..2], [2, tag::RING_DEPOSIT]);
            let tx = RingDepositIxData::deserialize(&bytes[2..]).unwrap();
            assert_eq!(tx.deposits.len(), 1);
            let d = &tx.deposits[0];
            let asset = if i == 0 {
                [0; 32]
            } else {
                mint.solana.to_bytes()
            };
            tree.append(&deposit_leaf(
                &asset,
                d.amount,
                &d.ring_data_hash,
                &d.owner_utxo_hash,
            ));
        } else {
            // Bind to the exact instruction whose proof the Rust verifier read.
            let (prefix, rest) = remaining.split_at(32 + 32 + 64 + 128 + 64 + 64 + 64 + 2);
            let n = u16::from_le_bytes(prefix[prefix.len() - 2..].try_into().unwrap()) as usize;
            let (wire, tail) = rest.split_at(n);
            assert!(wire == bytes);
            remaining = tail;
            assert_eq!(bytes[..2], [3, tag::RING_TRANSACT]);
            let tx = TransactIxData::deserialize(&bytes[2..]).unwrap();
            assert_eq!(tx.inputs.len(), 1);
            assert!(spent.insert(tx.inputs[0].nullifier_hash));
            if i == 1 || i == 4 {
                let read = |known: &[ShieldedAddress]| {
                    scan(
                        &service.keys,
                        &market.address,
                        Some(&market_key()),
                        known,
                        &assets,
                        &tx,
                        0,
                        tree.leaves,
                    )
                };
                assert!(read(&[other.address]).is_none());
                let (input, terms) = read(&[maker.address]).expect("unrecognized market order");
                let terms = terms.expect("missing order terms");
                assert_eq!(terms.side, if i == 1 { SIDE_BUY } else { SIDE_SELL });
                assert_eq!(terms.expiry, 9001);
                assert!(terms.limit > 0);
                assert_eq!(
                    input.utxo.amount,
                    if i == 1 {
                        400_000_000
                    } else {
                        3_000_000_000_000
                    }
                );
                assert_eq!(
                    input.utxo.asset,
                    if i == 1 { Mint::SOL } else { market.mint }
                );
                assert_eq!(terms.pay.to_bytes(), maker.address.to_bytes());
                orders.push((input, terms));
            }
            for output in &tx.outputs {
                tree.append(&output.utxo_hash)
            }
        }
        assert_eq!(hex(&tree.root()), roots[i]);
    }
    assert!(remaining.is_empty());
    assert_eq!((orders.len(), tree.leaves, spent.len()), (2, 7, 3));
    println!("All 5 roots match. The engine found both orders using the registered maker.");
    if settle {
        exercise_fills(tree, spent, orders, &market, &maker, &service);
        return;
    }
    let mut pool = std::env::var_os("GHOST_PROVE_HANDOFF").map(|_| Pool {
        prover: loopback(&["transfer_ring_1_2.key"]),
        tree,
        spent,
    });
    let mut cases = Vec::new();
    for (index, (input, order)) in orders.into_iter().enumerate() {
        let at = 7 + index as u64;
        let refund = refund_of(
            &order,
            &input,
            &market,
            &maker,
            Some(&maker.key),
            order.expiry + 1,
            &maker.solana,
            fe(333 + index as u64),
            at,
        );
        refund_relation(&refund.app);
        assert_eq!(to_bytes(&refund.app.private_tx_hash), refund.built.hash);
        if let Some(ref mut p) = pool {
            p.prove(std::slice::from_ref(&input), &refund.built, None);
            cases.push(Case {
                name: "refund",
                folder: "refund",
                expected: refund_statement(&refund.app),
                json: refund.app.to_json().unwrap(),
            });
        }
        let output = &refund.built.opened[0];
        let back = refunded_note(
            &le(refund.app.result),
            &refund.built.hash,
            field(&input.utxo.blinding),
            &maker,
            input.utxo.asset,
            input.utxo.amount,
            &output.utxo_hash,
            at,
        )
        .expect("maker refund");
        assert_eq!(back.nullifier, output.nullifier);
    }
    if pool.is_some() {
        assert_eq!(cases.len(), 2);
        prove_cases(cases)
    }
    println!("Recovered both full inputs in the offline model. No refund submitted.");
}

// A second, independent fork of the VM's seven-note history. Append two
// synthetic reserve commitments for a hypothetical graduated market.
// Its starting reserves are assumptions, not facts about the unopened VM account.
fn exercise_fills(
    mut tree: Tree,
    spent: HashSet<[u8; 32]>,
    orders: Vec<(WalletUtxo, Order)>,
    market: &Market,
    maker: &Wallet,
    service: &Wallet,
) {
    let master = tagged("synthetic replay only", &[]);
    let at = market.solana.to_bytes();
    let bps = 300;
    let config = config_of(
        market,
        bps,
        field(&maker.address.owner_hash().unwrap()),
        field(&wallet([49; 32]).address.owner_hash().unwrap()),
    );
    let opening = open_row(bps, [0, 16]).after();
    let mut state = trade_row(
        &opening,
        bps,
        &any_order(SIDE_BUY, &maker.address),
        gross_for(GRADUATION_QUOTE, bps).unwrap(),
        [20, 40],
    )
    .unwrap()
    .after();
    assert_eq!(state.phase, POOL);
    let mut reserves = vec![
        note(
            &market.address,
            Some(&market_key()),
            market.mint,
            state.x[0],
            7,
            fe(501),
            None,
        ),
        note(
            &market.address,
            Some(&market_key()),
            Mint::SOL,
            state.x[1] + state.x[2] + state.x[3] + DUST,
            8,
            fe(502),
            None,
        ),
    ];
    for held in &reserves {
        tree.append(&held.utxo_hash)
    }
    let mut pool = std::env::var_os("GHOST_PROVE_HANDOFF").map(|_| Pool {
        prover: loopback(&["transfer_ring_3_4.key"]),
        tree,
        spent,
    });
    let mut prior = None;
    let mut cases = Vec::new();
    for (index, (input, order)) in orders.into_iter().enumerate() {
        let v = state.version;
        let slot = 100 + 40 * index as u64;
        let first = 9 + 3 * index as u64;
        let amount = input.utxo.amount;
        assert!(
            trade_row(
                &state,
                bps,
                &order,
                amount,
                [order.expiry + 1, order.expiry + 1]
            )
            .is_none()
        );
        let row = trade_row(&state, bps, &order, amount, [slot, slot + 32]).expect("price limit");
        let secrets = Secrets {
            salt: [
                service_salt(&master, &at, v),
                service_salt(&master, &at, v + 1),
            ],
            keys: [
                service_pool_key(&master, &at, v),
                service_pool_key(&master, &at, v + 1),
            ],
            tags: std::array::from_fn(|i| service_tag(&master, &at, v, i as u8)),
            seed: service_seed(&master, &at, v, slot, &input.utxo_hash),
        };
        let secret = field(&input.utxo.blinding);
        reserves.push(input);
        let op = build(
            &row,
            config,
            &reserves,
            market,
            &service.solana,
            &service.keys,
            None,
            &secrets,
            first,
        );
        relation(&op.app);
        if let Some(expected) = prior {
            assert!(op.app.prior == expected)
        }
        prior = Some(op.app.successor);
        assert_eq!(to_bytes(&op.app.anchors[4]), op.built.hash);
        let public = statement(&op.app);
        if let Some(ref mut p) = pool {
            p.prove(&reserves, &op.built, None);
            cases.push(Case {
                name: "market",
                folder: "circuit",
                expected: public.clone(),
                json: op.app.to_json().unwrap(),
            });
        }
        let (values, salt, next) = reopen(&public, secrets.keys[1], market, first).unwrap();
        assert_eq!(values, row.new);
        assert!(salt == secrets.salt[1]);
        let asset = if index == 0 { market.mint } else { Mint::SOL };
        let payout = paid_notes(
            &public[AT_RESULT * 32..],
            &op.built.hash,
            secret,
            maker,
            asset,
            &[op.built.opened[2].utxo_hash],
            first + 2,
        )
        .unwrap();
        assert_eq!(payout.len(), 1);
        let received = payout[0].utxo.amount;
        assert_eq!(received, row.delta[0]);
        let sol = |x: [u64; 4]| x[1] + x[2] + x[3];
        if index == 0 {
            assert_eq!(state.x[0], row.new[0] + received);
            assert_eq!(sol(state.x) + amount, sol(row.new));
        } else {
            assert_eq!(state.x[0] + amount, row.new[0]);
            assert_eq!(sol(state.x), sol(row.new) + received);
        }
        println!(
            "Synthetic fill {} paid {} base units and balanced both assets",
            index + 1,
            received
        );
        state = row.after();
        reserves = next;
    }
    if pool.is_some() {
        assert_eq!(cases.len(), 2);
        prove_cases(cases)
    }
}
