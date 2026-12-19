// Included only in the isolated worker fixture. Rebuild the tree and wallets
// from successful instructions, independent of the worker's record and cache.
// All spending keys here are public throwaway fixture constants.
const FLOW_MASTER: [u8; 32] = [83; 32];
const FLOW_STAGES: [&str; 13] = [
    "fund", "open", "buy", "fill_buy", "sell", "fill_sell", "creator",
    "platform", "withdraw_seller", "withdraw_creator", "expired", "refund", "done",
];
const FLOW_MINT: &str = "4kMqpYdPsqi9AEzVuJMqQCn4kKY57QWXjxWQ3Rr6t9M6";

fn flow_platform() -> ShieldedAddress {
    let text = fs::read_to_string("/release/platform").unwrap();
    let payer = fs::read_to_string("/release/platform-wallet").unwrap();
    let raw: [u8; ADDRESS_BYTES] = unhex(&text).unwrap().try_into().unwrap();
    let platform = ShieldedAddress::from_bytes(&raw).unwrap();
    assert!(sound(&platform) && hex(&platform.to_bytes()) == text);
    assert!(platform.solana_address().unwrap().to_string() == payer);
    // deployments/mainnet/constants.json stores the owner hash little-endian.
    assert!(hex(&rev(&platform.owner_hash().unwrap())) ==
        "02f29a022adc5f86751c21a567849995212dbaf5d7b45ba8465c9174056ba218");
    platform
}

fn flow_bytes(data: &Value) -> Vec<u8> {
    STANDARD.decode(data.as_str().unwrap()).unwrap()
}

struct FlowBook {
    maker: Wallet,
    worker: Wallet,
    platform: ShieldedAddress,
    market: Market,
    tree: Tree,
    cursor: u64,
    slot: u64,
    opened: u64,
    graduated: u64,
    spent: HashSet<[u8; 32]>,
    state: State,
    salt: Field,
    prior: Field,
    reserves: Vec<WalletUtxo>,
    order: Option<Order>,
    bought: Option<WalletUtxo>,
    sale: Option<WalletUtxo>,
    fees: Option<WalletUtxo>,
}

impl FlowBook {
    fn new(platform: ShieldedAddress) -> Self {
        let maker = wallet([43; 32]);
        let worker = wallet(service_identity(&FLOW_MASTER));
        let mint = FLOW_MINT.parse::<Pubkey>().unwrap();
        let market = market_at(&mint.to_bytes(), &worker.address, 2);
        let config = config_of(&market, 300, field(&maker.address.owner_hash().unwrap()),
                               field(&platform.owner_hash().unwrap()));
        Self {
            maker, worker, platform, market, tree: Tree::new(), cursor: 0, slot: 0,
            opened: 0, graduated: 0, spent: HashSet::new(),
            state: State { x: [0; 4], phase: CURVE, version: 0 },
            salt: f(0), prior: creation_state_hash(config), reserves: vec![],
            order: None, bought: None, sale: None, fees: None,
        }
    }

    fn advance(&mut self, slot: u64) {
        assert!(slot > 0 && slot >= self.slot);
        // Multiple changes in a slot replace that slot's root.
        if slot != self.slot { self.cursor += 1; }
        self.slot = slot;
    }

    fn deposit(&mut self, data: &[u8], slot: u64, buy: bool) {
        assert_eq!(data[..2], [2, tag::RING_DEPOSIT]);
        let tx = RingDepositIxData::deserialize(&data[2..]).unwrap();
        let count = if buy { 1 } else { 2 };
        assert_eq!((tx.assets.len(), tx.deposits.len()), (count, count));
        assert!(matches!(tx.assets[0], DepositAssetKind::Sol));
        if !buy { assert!(matches!(tx.assets[1], DepositAssetKind::Spl { .. })); }
        for (i, d) in tx.deposits.iter().enumerate() {
            let entry = Entry {
                amount: d.amount, ring_data_hash: &d.ring_data_hash,
                owner_utxo: &d.owner_utxo_hash, body: &d.encrypted,
            };
            let plain = open_entry(&self.worker.keys, &entry).unwrap();
            let index = self.tree.leaves;
            let n = if buy {
                let expired = self.state.version == 5;
                assert_eq!((d.asset_index, d.amount), (0, if expired { 100_000_000 } else { 100_000_000_000 }));
                let (n, order) = scan_deposit(&plain, &self.market.address, Mint::SOL, &entry, index).unwrap();
                assert_eq!((order.side, order.pay), (SIDE_BUY, self.maker.address));
                assert_eq!(order.expiry, if expired { 64 } else { 9001 });
                self.order = Some(order);
                n
            } else {
                assert_eq!((d.asset_index, d.amount), ([1, 0][i], [SUPPLY, DUST][i]));
                scan_creation(&plain, &self.market.address, [self.market.mint, Mint::SOL][i], &entry, index).unwrap()
            };
            let asset = if d.asset_index == 0 { [0; 32] } else { self.market.base };
            assert_eq!(n.utxo_hash, deposit_leaf(&asset, d.amount, entry.ring_data_hash, entry.owner_utxo));
            self.tree.append(&n.utxo_hash);
            self.reserves.push(n);
        }
        self.advance(slot);
    }

    fn wallet_note(&self, tx: &TransactIxData, i: usize, asset: Mint, amount: u64) -> WalletUtxo {
        let (n, order) = scan(&self.maker.keys, &self.maker.address, Some(&self.maker.key),
                              &[], &[asset], tx, i, self.tree.leaves + i as u64).unwrap();
        assert_eq!((n.utxo.amount, order), (amount, None));
        n
    }

    fn append(&mut self, tx: &TransactIxData, slot: u64) {
        assert_eq!(tx.tree_contexts.len(), 1);
        assert_eq!(u64::from(tx.tree_contexts[0].utxo_tree_root_index), self.cursor);
        assert_eq!(tx.tree_contexts[0].nullifier_tree_root_index, 0);
        for n in &tx.inputs {
            assert_ne!(n.nullifier_hash, [0; 32]);
            assert!(self.spent.insert(n.nullifier_hash));
        }
        for o in &tx.outputs { self.tree.append(&o.utxo_hash); }
        self.advance(slot);
    }

    fn wallet_action(&mut self, kind: &str, data: &[u8], slot: u64) {
        assert_eq!(data[..2], [3, tag::RING_TRANSACT]);
        let tx = TransactIxData::deserialize(&data[2..]).unwrap();
        assert!(matches!(tx.circuit, CircuitId::AnonymousRingEddsa(1, 2, _, _)));
        assert_eq!(tx.inputs.len(), 1);
        let spent = match kind {
            "sell" => self.bought.take(),
            "withdraw_seller" => self.sale.take(),
            "withdraw_creator" => self.fees.take(),
            _ => unreachable!(),
        }.unwrap();
        assert_eq!(tx.inputs[0].nullifier_hash, spent.nullifier);
        let amount = spent.utxo.amount / 2;
        if kind == "sell" {
            assert!(tx.interface_transfers.is_empty());
            assert_eq!(tx.outputs.len(), 2);
            let (n, order) = scan(&self.worker.keys, &self.market.address, Some(&market_key()),
                &[self.maker.address], &[self.market.mint], &tx, 0, self.tree.leaves).unwrap();
            let order = order.unwrap();
            assert_eq!((order.side, order.pay, n.utxo.amount), (SIDE_SELL, self.maker.address, amount));
            self.wallet_note(&tx, 1, self.market.mint, spent.utxo.amount - amount);
            self.order = Some(order);
            self.reserves.push(n);
        } else {
            assert_eq!(tx.outputs.len(), 1);
            assert!(matches!(tx.interface_transfers.as_slice(),
                [InterfaceTransfer::SolWithdrawal { amount: sent }] if *sent == amount));
            self.wallet_note(&tx, 0, Mint::SOL, spent.utxo.amount - amount);
        }
        self.append(&tx, slot);
    }

    // Reconstruct the expected operation from the fixture identities, the
    // preceding checkpoint and the encrypted order. Assert fixed launch-tier
    // amounts separately so a regression in the worker arithmetic cannot pass
    // simply by reusing the same quote function.
    fn operation(&self, kind: &str, window: [u64; 2]) -> Op {
        let row = match kind {
            "open" => open_row(300, window),
            "fill_buy" | "fill_sell" => {
                let r = trade_row(&self.state, 300, &self.order.unwrap(), self.reserves[2].utxo.amount, window).unwrap();
                if kind == "fill_buy" {
                    assert_eq!((r.op, r.phase, r.change), (BUY, [CURVE, POOL], 8_683_893_541));
                    assert_eq!(r.new, [210_896_722_059_545, GRADUATION_QUOTE, 1_917_638_236, 821_844_958]);
                    assert_eq!(r.delta, [789_103_277_940_455, 2_739_483_194, 789_103_277_940_455, 821_844_958]);
                } else {
                    assert_eq!((r.op, r.phase, r.change), (SELL, [POOL, POOL], 0));
                    assert_eq!(r.new, [605_448_361_029_772, 30_854_026_041, 3_129_812_778, 1_341_348_333]);
                    assert_eq!(r.delta, [55_990_919_307, 1_731_677_917, 57_722_597_224, 519_503_375]);
                }
                r
            }
            "creator" | "platform" => {
                let platform = kind == "platform";
                let r = claim_row(&self.state, 300, platform, window).unwrap();
                assert_eq!(r.amount, if platform { 3_129_812_778 } else { 1_341_348_333 });
                assert_eq!(r.new[..2], self.state.x[..2]);
                assert!(claim_row(&r.after(), 300, platform, window).is_none());
                r
            }
            _ => unreachable!(),
        };
        let v = self.state.version;
        assert_eq!(row.version, v);
        let at = self.market.solana.to_bytes();
        let (subject, payee) = match row.op {
            OPEN => ([0; 32], None),
            CLAIM_PLATFORM => ([3; 32], Some(&self.platform)),
            CLAIM_CREATOR => ([4; 32], Some(&self.maker.address)),
            BUY | SELL => (self.reserves[2].utxo_hash, None),
            _ => unreachable!(),
        };
        let key = |n| service_pool_key(&FLOW_MASTER, &at, n);
        let secrets = Secrets {
            salt: [self.salt, service_salt(&FLOW_MASTER, &at, v + 1)],
            keys: [if v == 0 { f(0) } else { key(v) }, key(v + 1)],
            tags: std::array::from_fn(|j| service_tag(&FLOW_MASTER, &at, v, j as u8)),
            seed: service_seed(&FLOW_MASTER, &at, v, window[0], &subject),
        };
        let config = config_of(&self.market, 300, field(&self.maker.address.owner_hash().unwrap()),
                               field(&self.platform.owner_hash().unwrap()));
        let payer = if v == 0 { &self.maker } else { &self.worker };
        let op = build(&row, config, &self.reserves, &self.market, &payer.solana, &self.worker.keys,
                       payee, &secrets, self.tree.leaves);
        relation(&op.app);
        assert!(op.app.prior == self.prior);
        op
    }

    fn settle(&mut self, op: &Op, tx: &TransactIxData, checkpoint: &[u8], slot: u64) {
        let r = &op.row;
        assert!((r.window[0]..=r.window[1]).contains(&slot));
        assert!(tx.interface_transfers.is_empty() && tx.messages.is_empty());
        assert_eq!(tx.private_tx_hash, op.built.hash);
        assert!(tx.inputs.iter().map(|n| n.nullifier_hash).eq(op.inputs.iter().map(|n| n.nullifier)));
        assert!(tx.outputs.iter().map(|n| n.utxo_hash).eq(op.built.opened.iter().map(|n| n.utxo_hash)));
        let first = self.tree.leaves;
        let key = service_pool_key(&FLOW_MASTER, &self.market.solana.to_bytes(), r.version + 1);
        let (balances, salt, notes) = reopen(checkpoint, key, &self.market, first).unwrap();
        assert_eq!(balances, r.new);
        assert!(salt == op.app.salt[1]);
        assert!(reopen(checkpoint, key + f(1), &self.market, first).is_none());
        for (i, n) in notes.iter().enumerate() {
            assert_eq!(n.utxo_hash, tx.outputs[i].utxo_hash);
        }
        let public = statement(&op.app);
        let result = &public[AT_RESULT * 32..];
        if r.op == CLAIM_PLATFORM {
            // The recipient is public. Recompute the paid commitment using
            // the result in the instruction. Never load a platform secret.
            let nonce = field(&tx.private_tx_hash);
            let paid: [Field; 4] = std::array::from_fn(|i| fe_of(result, i) - result_pad(key, nonce, i as u64));
            assert_eq!(small(&paid[0]), Some(r.amount));
            assert!(paid[2] == f(0) && paid[3] == f(0));
            let out = note(&self.platform, None, Mint::SOL, r.amount, first + 2, to_bytes(&paid[1]), None);
            assert_eq!(out.utxo_hash, tx.outputs[2].utxo_hash);
            assert!(scan(&self.maker.keys, &self.maker.address, Some(&self.maker.key),
                         &[], &[Mint::SOL], tx, 2, first + 2).is_none());
        } else if r.op != OPEN {
            let asset = if r.op == BUY { self.market.mint } else { Mint::SOL };
            let (secret, amount) = if r.op == CLAIM_CREATOR {
                (key, r.amount)
            } else {
                (field(&self.reserves[2].utxo.blinding), r.delta[0])
            };
            let hashes: Vec<_> = tx.outputs[2..].iter().map(|o| o.utxo_hash).collect();
            let paid = paid_notes(result, &tx.private_tx_hash, secret, &self.maker, asset, &hashes, first + 2).unwrap();
            let received = self.wallet_note(tx, 2, asset, amount);
            assert_eq!(received.nullifier, paid[0].nullifier);
            assert_eq!(paid.get(1).map_or(0, |n| n.utxo.amount), r.change);
            if r.change != 0 {
                let change = self.wallet_note(tx, 3, Mint::SOL, r.change);
                assert_eq!(change.nullifier, paid[1].nullifier);
            }
            match r.op {
                BUY => self.bought = Some(received),
                SELL => self.sale = Some(received),
                CLAIM_CREATOR => self.fees = Some(received),
                _ => unreachable!(),
            }
        }
        self.state = r.after();
        self.salt = salt;
        self.prior = op.app.successor;
        self.reserves = notes;
        self.order = None;
        self.append(tx, slot);
    }

    fn replay_market(&mut self, kind: &str, data: &[u8], account: &[u8], slot: u64) {
        assert_eq!(data[0], 24);
        let fresh = &data[1..1 + FRESH];
        let op = self.operation(kind, [n64(&fresh[33..41]), n64(&fresh[41..49])]);
        let public = statement(&op.app);
        assert_eq!(fresh, fresh_of(&public).as_slice());
        let pool = carried(data).unwrap();
        assert!(pool[..PROOF_BYTES].iter().any(|b| *b != 0));
        let tx = TransactIxData::deserialize(&pool[PROOF_BYTES..]).unwrap();
        let checkpoint = published(account).expect("confirmed ECHO market account");
        let row = &op.row;
        if row.op == OPEN { self.opened = slot; }
        if row.op == BUY { self.graduated = slot; }
        assert_eq!(n64(&account[P_VERSION..P_PHASE]), row.version + 1);
        assert_eq!(n64(&account[P_PHASE..P_STATE]), row.phase[1]);
        assert_eq!(n64(&account[P_SLOT..P_CREATED]), slot);
        assert_eq!(n64(&account[P_OPENED..P_GRADUATED]), self.opened);
        assert_eq!(n64(&account[P_GRADUATED..P_BUMP]), self.graduated);
        assert_eq!(&account[P_CREATOR..P_MINT], self.maker.solana.as_ref());
        assert_eq!(account[P_MINT..P_NAME], self.market.base);
        assert_eq!(account[P_BUMP], self.market.bump);
        assert_eq!(checkpoint[..256], public[..256]);
        assert_eq!(fe_of(&checkpoint, AT_SUCCESSOR), op.app.successor);
        self.settle(&op, &tx, &checkpoint, slot);
    }

    fn refund(&mut self, data: Option<&[u8]>, slot: u64) {
        let spent = self.reserves.pop().unwrap();
        let order = self.order.take().unwrap();
        assert_eq!((order.expiry, spent.leaf_index, spent.utxo.amount), (64, 22, 100_000_000));
        assert!(slot > order.expiry && self.state.version == 5);
        let tx = if let Some(data) = data {
            assert_eq!(data[0], 25);
            assert_eq!(data[1..33], self.market.base);
            assert_eq!(n64(&data[33..41]), order.expiry + 1);
            let payload = carried(data).unwrap();
            assert!(payload[..PROOF_BYTES].iter().any(|b| *b != 0));
            let tx = TransactIxData::deserialize(&payload[PROOF_BYTES..]).unwrap();
            let recovered = refunded_note(&data[41..73], &tx.private_tx_hash,
                field(&spent.utxo.blinding), &self.maker, Mint::SOL, spent.utxo.amount,
                &tx.outputs[0].utxo_hash, self.tree.leaves).unwrap();
            assert_eq!(recovered.nullifier, self.wallet_note(&tx, 0, Mint::SOL, spent.utxo.amount).nullifier);
            tx
        } else {
            // Public model only. The operator path reads the confirmed refund.
            let seed = service_seed(&FLOW_MASTER, &self.market.solana.to_bytes(), u64::MAX, slot, &spent.utxo_hash);
            let r = refund_of(&order, &spent, &self.market, &self.worker, None, order.expiry + 1,
                              &self.worker.solana, seed, self.tree.leaves);
            refund_relation(&r.app);
            let proofs = spend_proofs(std::slice::from_ref(&spent), &self.tree, self.cursor, self.tree.nf.root());
            let tx = prove_ring(&local_prover(), &r.built.proof_inputs, &proofs, None, &Keys(vec![&market_key()]));
            assert_eq!(tx.private_tx_hash, r.built.hash);
            let statement = refund_statement(&r.app);
            let recovered = refunded_note(&statement[160..], &tx.private_tx_hash, field(&spent.utxo.blinding),
                &self.maker, Mint::SOL, spent.utxo.amount, &tx.outputs[0].utxo_hash, self.tree.leaves).unwrap();
            assert_eq!(recovered.nullifier, self.wallet_note(&tx, 0, Mint::SOL, spent.utxo.amount).nullifier);
            tx
        };
        assert!(tx.interface_transfers.is_empty() && tx.messages.is_empty());
        assert_eq!((tx.inputs.len(), tx.outputs.len()), (1, 1));
        assert_eq!(tx.inputs[0].nullifier_hash, spent.nullifier);
        self.append(&tx, slot);
    }

    fn next(&self, kind: &str) -> Value {
        let e = env();
        let mut out = json!({
            "creator_address": hex(&self.maker.address.to_bytes()),
            "leaves": self.tree.leaves, "root": hex(&self.tree.root()),
            "cursor": self.cursor, "version": self.state.version, "phase": self.state.phase,
            "creator_fee": self.state.x[3], "platform_fee": self.state.x[2], "next": kind,
        });
        let ix = match kind {
            "buy" => {
                out["lamports"] = json!(100_000_000_000u64);
                flow_buy(&e, &self.maker, &self.market, false)
            }
            "expired" => {
                out["lamports"] = json!(100_000_000u64);
                flow_buy(&e, &self.maker, &self.market, true)
            }
            "sell" => flow_sell(&e, &self.maker, &self.market, self.bought.as_ref().unwrap(),
                                &self.tree, self.cursor),
            "withdraw_seller" | "withdraw_creator" => {
                let n = if kind == "withdraw_seller" { &self.sale } else { &self.fees };
                let (ix, amount, to) = flow_withdraw(&e, &self.maker, n.as_ref().unwrap(), &self.tree, self.cursor);
                assert_eq!(amount, if kind == "withdraw_seller" { 27_995_459_653 } else { 670_674_166 });
                out["lamports"] = json!(amount);
                out["recipient"] = json!(to.to_string());
                ix
            }
            "done" => {
                assert_eq!(self.state, State {
                    x: [605_448_361_029_772, 30_854_026_041, 0, 0], phase: POOL, version: 5,
                });
                assert_eq!((self.tree.leaves, self.spent.len()), (24, 16));
                assert!(self.bought.is_none() && self.sale.is_none() && self.fees.is_none());
                return out
            }
            _ => return out,
        };
        out["instruction"] = public_instruction(&ix);
        out
    }
}

fn flow_read(var: &str) -> Value {
    serde_json::from_slice(&fs::read(PathBuf::from(std::env::var_os(var).unwrap())).unwrap()).unwrap()
}

// Operator only. One fresh process per prefix of confirmed instructions.
// The caller compares each reconstructed root and cursor with Agave.
#[test]
fn worker_flow() {
    let request = flow_read("GHOST_FLOW_IN");
    assert_eq!(request["mint"], FLOW_MINT);
    assert_eq!(env().app.to_string(), "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp");
    let history = request["history"].as_array().unwrap();
    assert!(history.len() < FLOW_STAGES.len());
    let mut book = FlowBook::new(flow_platform());
    for (i, action) in history.iter().enumerate() {
        let slot = action["slot"].as_u64().unwrap();
        let data = flow_bytes(&action["data"]);
        match FLOW_STAGES[i] {
            "fund" | "buy" | "expired" => book.deposit(&data, slot, i != 0),
            "refund" => book.refund(Some(&data), slot),
            kind @ ("sell" | "withdraw_seller" | "withdraw_creator") => book.wallet_action(kind, &data, slot),
            kind => book.replay_market(kind, &data, &flow_bytes(&action["market"]), slot),
        }
    }
    let out = book.next(FLOW_STAGES[history.len()]);
    let path = PathBuf::from(std::env::var_os("GHOST_FLOW_OUT").unwrap());
    assert!(!path.exists());
    fs::write(path, serde_json::to_vec(&out).unwrap()).unwrap();
}

// Only the fields consumed by Service::passed. No fabricated application
// proof or signed transaction. The validator test handles those separately.
fn model_checkpoint(op: &Op, pool: &[u8]) -> Vec<u8> {
    let e = env();
    let mut outer = vec![24];
    outer.extend_from_slice(&fresh_of(&statement(&op.app)));
    let mut inner = vec![tag::RING_TRANSACT];
    inner.extend_from_slice(pool);
    groups_bytes(&[InstructionGroup {
        outer: ParsedInstruction::new(e.app, vec![], outer, 1),
        inner: vec![ParsedInstruction::new(e.spp, vec![], inner, 2)],
    }])
}

// A new service object for each prefix. Replay only the checkpoint reader,
// which runs after the service has recognized a confirmed instruction group.
// Verify every version, including the buy that graduates the market.
fn model_recover(book: &FlowBook, config: &[u8], records: &[(Vec<u8>, u64, State)]) {
    let dir = PathBuf::from(std::env::var_os("GHOST_WORKER_FIXTURE").unwrap())
        .with_file_name(format!("checkpoint-{}", records.len()));
    fs::create_dir(&dir).unwrap();
    let mut reader = Service::new(FLOW_MASTER, book.platform, dir.join("no-tool"),
        dir.join("no-market"), dir.join("no-refund"), dir.clone(), 30_000, 1, 0, None, true);
    reader.listings.push(Listing {
        market: book.market.clone(), creator_wallet: book.maker.solana, created: 0,
        creation: vec![], reserve_leaf: None, bps: 300, config: config.to_vec(),
        doors: 0, state: None, shown: None,
    });
    for (record, first, expected) in records {
        let groups = groups_of_bytes(record).unwrap();
        assert_eq!(groups.len(), 1);
        let g = &groups[0];
        assert_eq!(g.inner.len(), 1);
        reader.passed(0, &g.outer, &g.inner[0], *first);
        assert_eq!(reader.listings[0].state, Some(*expected));
    }
    assert_eq!(reader.listings[0].state, Some(book.state));
    assert_eq!(reader.listings[0].doors, book.state.version);
    fs::remove_dir(&dir).unwrap();
}

// CI model. Exercise the native relation and the loopback SPR prover with
// a synthetic fee recipient. No Xark application proof or validator here.
#[test]
fn worker_flow_model() {
    let fixture = flow_read("GHOST_WORKER_FIXTURE");
    let mut book = FlowBook::new(wallet([49; 32]).address);
    let prover = local_prover();
    let mut records = Vec::new();
    let mut config = Vec::new();
    for (i, kind) in FLOW_STAGES.iter().copied().enumerate() {
        let slot = 100 + i as u64;
        let next = book.next(kind);
        let read_ix = || flow_bytes(&next["instruction"]["data"]);
        match kind {
            "fund" => book.deposit(&flow_bytes(&fixture["deposit"]["data"]), slot, false),
            "buy" | "expired" => book.deposit(&read_ix(), slot, true),
            "refund" => book.refund(None, slot),
            "sell" | "withdraw_seller" | "withdraw_creator" => book.wallet_action(kind, &read_ix(), slot),
            "done" => assert_eq!(book.cursor, 12),
            _ => {
                let op = book.operation(kind, [slot, slot + 32]);
                let spends = spend_proofs(&op.inputs, &book.tree, book.cursor, book.tree.nf.root());
                let tx = prove_ring(&prover, &op.built.proof_inputs, &spends, None, &Keys(vec![&market_key()]));
                let raw = tx.serialize().unwrap();
                let decoded = TransactIxData::deserialize(&raw).unwrap();
                let public = statement(&op.app);
                if records.is_empty() { config.extend_from_slice(&public[..256]); }
                assert_eq!(config, public[..256]);
                records.push((model_checkpoint(&op, &raw), book.tree.leaves, op.row.after()));
                book.settle(&op, &decoded, &public, slot);
                model_recover(&book, &config, &records);
            }
        }
    }
}
