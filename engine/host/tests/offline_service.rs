//! Exercise the same source files as the service binary. Only synthetic notes
//! and a loopback socket are used. No prover, validator, private files or RPC.
#![allow(dead_code, unused_imports)]
include!("../src/core.rs");
include!("../src/node.rs");
include!("../src/door.rs");
include!("../src/service.rs");

// Drive exactly one HTTP connection, with an explicit stand-in for the worker.
// Only a parsed, supported request should ever be delivered to that worker.
fn round_trip(request: String, expected: Option<(&str, Value)>, status: u16, reply: Value) {
    let timeout = Duration::from_secs(5);
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let mut client = TcpStream::connect_timeout(&listener.local_addr().unwrap(), timeout).unwrap();
    let (stream, _) = listener.accept().unwrap();
    let (sender, receiver) = channel();
    let reader = std::thread::spawn(move || inside(stream, &sender));
    client.set_write_timeout(Some(timeout)).unwrap();
    client.set_read_timeout(Some(timeout)).unwrap();
    client.write_all(request.as_bytes()).unwrap();
    client.shutdown(Shutdown::Write).unwrap();
    if let Some((path, value)) = expected {
        let asked = receiver
            .recv_timeout(timeout)
            .expect("a question for the worker");
        assert_eq!(asked.door, path);
        assert_eq!(asked.body, value);
        asked.tell.send(reply.clone()).unwrap();
    } else {
        // A dropped worker makes accidental dispatch return 503 instead of
        // hanging this test. Then the error assertions below will fail.
        drop(receiver);
    }
    let mut response = Vec::new();
    client.read_to_end(&mut response).unwrap();
    reader.join().unwrap();
    let text = std::str::from_utf8(&response).unwrap();
    let (head, body) = text.split_once("\r\n\r\n").unwrap();
    assert!(head.starts_with(&format!("HTTP/1.1 {status} ")));
    assert!(
        head.lines()
            .any(|line| line == format!("Content-Length: {}", body.len()))
    );
    assert_eq!(serde_json::from_str::<Value>(body).unwrap(), reply);
}

#[test]
fn http_dispatch_and_closed_worker() {
    let quote = json!({"side":"buy","amount":"1875"});
    let posted = format!(
        "POST /quote HTTP/1.1\r\nContent-Length: {}\r\n\r\n{}",
        quote.to_string().len(),
        quote
    );
    round_trip(posted, Some(("/quote", quote)), 200, word("TEST-REPLY"));
    let status = "GET /status HTTP/1.1\r\n\r\n".to_string();
    round_trip(
        status.clone(),
        Some(("/status", json!({}))),
        200,
        word("TEST-REPLY"),
    );
    round_trip(status, None, 503, word("NOT-NOW"));
}

#[test]
fn http_rejects_bad_requests_before_dispatch() {
    for (request, status) in [
        ("POST /quote HTTP/1.1\r\nContent-Length: 2\r\n\r\n[]", 400),
        ("POST /market HTTP/1.1\r\nContent-Length: 4\r\n\r\n{}", 400),
        ("GET /market HTTP/1.1\r\n\r\n", 404),
        (
            "POST /quote HTTP/1.1\r\nTransfer-Encoding: chunked\r\n\r\n",
            400,
        ),
        (
            "POST /market HTTP/1.1\r\nContent-Length: 16385\r\n\r\n",
            413,
        ),
    ] {
        let said = if status == 404 {
            "NO-SUCH-DOOR"
        } else {
            "NOT-A-QUESTION"
        };
        round_trip(request.into(), None, status, word(said));
    }
}

#[test]
fn record_decoder_checks_the_previous_hash_and_only_accepts_complete_groups() {
    let instruction = |height| {
        ParsedInstruction::new(
            Pubkey::new_from_array([11; 32]),
            vec![Pubkey::new_from_array([12; 32])],
            vec![3, 4],
            height,
        )
    };
    let data = groups_bytes(&[InstructionGroup {
        outer: instruction(1),
        inner: vec![instruction(2)],
    }]);
    let groups = groups_of_bytes(&data).unwrap();
    assert_eq!(groups_bytes(&groups), data);
    assert!(groups_of_bytes(&data[..data.len() - 1]).is_none());
    let mut extra = data.clone();
    extra.push(0);
    assert!(groups_of_bytes(&extra).is_none());

    // Encode the documented framing independently, then exercise the service's
    // restart reader. A damaged or partial record must not advance the cursor.
    let previous = [23; 32];
    let mut entry = vec![BLOCK];
    entry.extend_from_slice(&17u64.to_le_bytes());
    entry.extend_from_slice(&data);
    let digest = Sha256::hashv(&[&previous, &entry]).unwrap();
    let mut framed = (entry.len() as u32).to_le_bytes().to_vec();
    framed.extend_from_slice(&entry);
    framed.extend_from_slice(&digest);
    assert_eq!(
        line_at(&framed, 0, &previous),
        Some((BLOCK, 17, data.as_slice(), digest, framed.len()))
    );
    assert!(line_at(&framed, 0, &[24; 32]).is_none());
    for end in 0..framed.len() {
        assert!(line_at(&framed[..end], 0, &previous).is_none());
    }
    framed[13] ^= 1;
    assert!(line_at(&framed, 0, &previous).is_none());
}

// A host-only sequence of the same SDK transactions and witnesses the worker
// prepares. The leaves here are synthetic indices, with no ledger or mint.
#[test]
fn market_transitions_and_note_recovery() {
    for bps in [200, 300, 400] {
        exercise_market(bps);
    }
}

fn exercise_market(bps: u64) {
    let master = tagged("offline service test", &[&bps.to_le_bytes()]);
    let service = wallet(service_identity(&master));
    let creator = wallet([24; 32]);
    let trader = wallet([25; 32]);
    let platform = wallet([26; 32]);
    let market = market_at(&[27; 32], &service.address, 2);
    let at = market.solana.to_bytes();
    let config = config_of(
        &market,
        bps,
        field(&creator.address.owner_hash().unwrap()),
        field(&platform.address.owner_hash().unwrap()),
    );
    let key = market_key();
    let deposit = |asset, amount, index, order: Option<Order>| {
        note(
            &market.address,
            Some(&key),
            asset,
            amount,
            index,
            fe(index + 1),
            order.as_ref(),
        )
    };
    let mut notes = vec![
        deposit(market.mint, SUPPLY, 0, None),
        deposit(Mint::SOL, DUST, 1, None),
    ];
    let mut leaf = 2;
    let mut salt = f(0);
    let mut prior = creation_state_hash(config);
    let mut state = State {
        x: [0; 4],
        phase: CURVE,
        version: 0,
    };
    let (mut base_out, mut quote_in) = (0, 0);
    let (mut fees, mut creator_fees) = (0, 0);

    for version in 0u64..6 {
        let slot = 100 + version * 40;
        let window = [slot, slot + 32];
        let row = match version {
            0 => open_row(bps, window),
            1..=3 => {
                let buy = version != 3;
                let side = if buy { SIDE_BUY } else { SIDE_SELL };
                let amount = match version {
                    1 => 1_250_000_000,
                    2 => 100_000_000_000,
                    _ => base_out / 2,
                };
                let mut order = any_order(side, &trader.address);
                order.nonce = 110 + version;
                order.expiry = window[1];
                order.limit = price_of(&trade_row(&state, bps, &order, amount, window).unwrap());
                let row = trade_row(&state, bps, &order, amount, window).unwrap();
                let mut tighter = order;
                if buy {
                    tighter.limit -= 1;
                } else {
                    tighter.limit += 1;
                }
                assert!(trade_row(&state, bps, &tighter, amount, window).is_none());
                assert!(trade_row(&state, bps, &order, amount, [slot + 1, slot + 33]).is_none());
                if version == 2 {
                    assert_eq!(row.phase, [CURVE, POOL]);
                    assert_eq!(row.new[1], GRADUATION_QUOTE);
                    assert!(row.change > 0);
                }
                if buy {
                    quote_in += amount - row.change;
                    base_out += row.delta[0];
                } else {
                    assert_eq!(row.phase, [POOL, POOL]);
                    quote_in -= row.delta[0];
                    base_out -= amount;
                }
                fees += row.delta[1];
                creator_fees += row.delta[1] * 3 / 10;
                let asset = if buy { Mint::SOL } else { market.mint };
                notes.push(deposit(asset, amount, leaf, Some(order)));
                leaf += 1;
                row
            }
            4 | 5 => {
                let claim = claim_row(&state, bps, version == 5, window).unwrap();
                assert_eq!(
                    claim.amount,
                    if version == 4 {
                        creator_fees
                    } else {
                        fees - creator_fees
                    }
                );
                quote_in -= claim.amount;
                claim
            }
            _ => unreachable!(),
        };
        let payee = match version {
            4 => Some(&creator),
            5 => Some(&platform),
            _ => None,
        };
        assert_eq!(row.version, version);
        // Match the service's subject and payer for prepare() on each path.
        let subject = match row.op {
            OPEN => [0; 32],
            CLAIM_PLATFORM => [3; 32],
            CLAIM_CREATOR => [4; 32],
            BUY | SELL => notes[2].utxo_hash,
            _ => unreachable!(),
        };
        let payer = if row.op == OPEN { &creator } else { &service };
        let next = service_pool_key(&master, &at, version + 1);
        let secrets = Secrets {
            salt: [salt, service_salt(&master, &at, version + 1)],
            keys: [
                if version == 0 {
                    f(0)
                } else {
                    service_pool_key(&master, &at, version)
                },
                next,
            ],
            tags: std::array::from_fn(|j| service_tag(&master, &at, version, j as u8)),
            seed: service_seed(&master, &at, version, slot, &subject),
        };
        let mut op = build(
            &row,
            config,
            &notes,
            &market,
            &payer.solana,
            &service.keys,
            payee.map(|w| &w.address),
            &secrets,
            leaf,
        );
        relation(&op.app);
        assert!(op.app.prior == prior);
        prior = op.app.successor;
        let public = statement(&op.app);
        assert_eq!(public.len(), FIELDS * 32);
        state = row.after();

        let (restored, opened_salt, reserves) = reopen(&public, next, &market, leaf).unwrap();
        assert_eq!(restored, state.x);
        for (note, output) in reserves.iter().zip(&op.built.opened) {
            assert_eq!(note.utxo_hash, output.utxo_hash);
        }
        assert!(reopen(&public, next + f(1), &market, leaf).is_none());
        assert_eq!(reserves[0].utxo.amount + base_out, SUPPLY);
        assert_eq!(reserves[1].utxo.amount, quote_in + DUST);
        salt = opened_salt;
        if version > 0 {
            let (secret, recipient, asset, expected) = if row.order.is_some() {
                let asset = if row.op == BUY {
                    market.mint
                } else {
                    Mint::SOL
                };
                (field(&notes[2].utxo.blinding), &trader, asset, row.delta[0])
            } else {
                (next, payee.unwrap(), Mint::SOL, row.amount)
            };
            let outputs = op.built.opened[2..]
                .iter()
                .map(|n| n.utxo_hash)
                .collect::<Vec<_>>();
            let recover = |k| {
                paid_notes(
                    &public[AT_RESULT * 32..],
                    &op.built.hash,
                    k,
                    recipient,
                    asset,
                    &outputs,
                    leaf + 2,
                )
            };
            let paid = recover(secret).unwrap();
            assert_eq!(paid[0].utxo.amount, expected);
            assert_eq!(paid.get(1).map_or(0, |n| n.utxo.amount), row.change);
            assert!(recover(secret + f(1)).is_none());
        }
        notes = reserves;
        leaf += op.built.opened.len() as u64;
        if version == 2 {
            op.app.change += f(1);
            assert!(!accepted(&op.app), "changed graduation payout");
        }
    }
    assert_eq!(state.x[2..], [0, 0]);
    for platform in [false, true] {
        assert!(claim_row(&state, bps, platform, [400, 432]).is_none());
    }
}
