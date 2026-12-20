// Included only in the seeded local Agave test binary.
// The SPL issuance and associated account are independent of the Ghost program.
// Recompute the market, ring, both shielded notes, prior state and tree from
// the seeded ID. No production note or setup material enters the fixture.
#[test]
#[ignore = "isolated fixture generation only"]
fn seeded_creation() {
    let source = PathBuf::from(std::env::var_os("GHOST_FIXTURE_CREATION").unwrap());
    let original: Value = serde_json::from_slice(&fs::read(source).unwrap()).unwrap();
    let destination = PathBuf::from(std::env::var_os("GHOST_FIXTURE_OUTPUT").unwrap());
    assert!(!destination.exists());
    let e = env();
    assert_eq!(e.app.to_bytes(), [84; 32]);
    let creator = wallet([43; 32]);
    let platform = wallet([172; 32]); // V68A signed_service.rs, platform role
    let scanner = wallet([47; 32]);
    let worker = wallet(service_identity(&FLOW_MASTER));
    let creator_hash = creator.address.owner_hash().unwrap();
    let platform_hash = platform.address.owner_hash().unwrap();
    let mint: Pubkey = FLOW_MINT.parse().unwrap();
    let account = pda::associated_token_address(&creator.solana, &mint);
    assert_eq!(original["mint"], mint.to_string());
    assert_eq!(original["source"], account.to_string());
    let market = market_at(&mint.to_bytes(), &scanner.address, 2);
    let active = market_at(&mint.to_bytes(), &worker.address, 2);
    assert_eq!(market.solana, active.solana);
    assert_ne!(original["market"], market.solana.to_string());
    let owner = market.address.owner_hash().unwrap();
    assert_eq!(owner, active.address.owner_hash().unwrap());
    let config = config_of(&market, 300, field(&creator_hash), field(&platform_hash));
    let mut tree = Tree::new();
    let mut anchors = [[0u8; 32]; 2];
    let mut entries = Vec::new();
    let key = market_key();
    for (i, (asset, amount)) in [(market.mint, SUPPLY), (Mint::SOL, DUST)]
        .into_iter()
        .enumerate()
    {
        let blinding = fe(3100 + i as u64);
        let committed = note(
            &market.address,
            Some(&key),
            asset,
            amount,
            i as u64,
            blinding,
            None,
        );
        let hidden_owner = owner_utxo_hash(&owner, &blinding).unwrap();
        assert_eq!(
            committed.utxo_hash,
            deposit_leaf(asset.asset.as_array(), amount, &[0; 32], &hidden_owner)
        );
        anchors[i] = rev(&committed.utxo_hash);
        tree.append(&committed.utxo_hash);
        let index = [i as u8];
        entries.push(RingAssetDeposit {
            asset: if i == 0 {
                DepositAsset::Spl(DepositSplAccounts {
                    mint,
                    user_token: account,
                    token_program: e.token,
                })
            } else {
                DepositAsset::Sol
            },
            amount,
            view_tag: tagged("seeded ECHO creation tag", &[&index]),
            encrypted: deposit_body(
                &creator.keys,
                &tagged("seeded ECHO creation context", &[&index]),
                &market.address,
                [101 + i as u8; 16],
                &creation_body(&blinding),
            ),
            owner_utxo_hash: hidden_owner,
            ring_data_hash: [0; 32],
        });
    }
    let creation = create(
        &e,
        &market.solana,
        &creator.solana,
        &mint,
        300,
        &rev(&creator_hash),
        &le(creation_state_hash(config)),
        &anchors,
        b"ECHO",
        b"ECHO",
        b"",
    );
    let supply = deposit(&e, creator.solana, entries);
    let result = json!({
        "creation": {
            "mint": FLOW_MINT,
            "source": account.to_string(),
            "issue": original["issue"],
            "market": market.solana.to_string(),
            "root": hex(&tree.root()),
            "create": public_instruction(&creation),
            "deposit": public_instruction(&supply),
        },
        "constants": {
            "program": e.app.to_string(),
            "id": hex(&RING),
            "ringField": hex(&le(ring())),
            "platform": hex(&rev(&platform_hash)),
        },
        "platform": hex(&platform.address.to_bytes()),
        "platform-wallet": platform.solana.to_string(),
    });
    fs::write(destination, serde_json::to_vec(&result).unwrap()).unwrap();
}
