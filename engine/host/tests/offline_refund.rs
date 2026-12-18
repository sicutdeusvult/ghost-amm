//! Run the host's actual refund builder, relation and receiver using synthetic
//! notes. This evaluates constraints natively. No proof, chain or RPC is used.
#![allow(dead_code, unused_imports)]
include!("../src/core.rs");

// Keep the transaction hash and result consistent after changing a note.
// Rejection must then come from the rules on the notes themselves.
fn rebind(x: &mut OrderRefundInputs) {
    x.private_tx_hash = spr_circuit::poseidon(&[
        x.spent.hash().unwrap(), x.paid.hash().unwrap(), f(0), x.private_blinding,
    ]).unwrap();
    x.result = x.paid.blinding + result_pad(x.spent.blinding, x.private_tx_hash, 0);
}

fn exercise_refund(side: u64) {
    let user = wallet([11; 32]);
    let service = wallet([22; 32]);
    let payer = wallet([33; 32]);
    let market = market_at(&[44; 32], &service.address, 7);
    let order = Order { side, limit: 12_000_000, expiry: 100, nonce: 17, pay: user.address };
    let asset = if side == SIDE_BUY { Mint::SOL } else { market.mint };
    let amount = 5_000_001;
    let spent = note(&market.address, Some(&market_key()), asset, amount, 13, fe(101), Some(&order));
    let mut refund = refund_of(
        &order, &spent, &market, &user, Some(&user.key), order.expiry + 1,
        &payer.solana, fe(203), 14,
    );
    let x = &mut refund.app;
    refund_relation(x);
    let public = refund_statement(x);
    assert_eq!(public.len(), 6 * 32);
    assert_eq!(fe_of(&public, 3), f(order.expiry + 1));
    assert_eq!(&public[128..160], &rev(&refund.built.hash));

    let output = &refund.built.opened[0];
    let recover = |recipient: &Wallet, result: &[u8]| refunded_note(
        result, &refund.built.hash, field(&spent.utxo.blinding), recipient, asset,
        amount, &output.utxo_hash, 14,
    );
    let recovered = recover(&user, &public[160..]).expect("maker recovers the refund");
    assert_eq!(recovered.utxo_hash, output.utxo_hash);
    assert_eq!(recovered.nullifier, output.nullifier);
    assert_eq!(recovered.utxo.amount, amount);
    assert_eq!(recovered.utxo.asset, asset);
    assert!(recover(&payer, &public[160..]).is_none());
    assert!(recover(&user, &le(x.result + f(1))).is_none());

    for too_early in [order.expiry - 1, order.expiry] {
        x.not_before = f(too_early);
        assert!(!refund_accepted(x), "refund before expiry");
    }
    x.not_before = f(order.expiry + 1);
    x.order[3] += f(1);
    assert!(!refund_accepted(x), "changed order nonce");
    x.order[3] -= f(1);
    x.private_tx_hash += f(1);
    assert!(!refund_accepted(x), "changed transaction hash");
    rebind(x);
    x.result += f(1);
    assert!(!refund_accepted(x), "changed result");
    rebind(x);
    refund_relation(x);

    let original = x.paid.clone();
    x.paid.amount -= 1;
    rebind(x);
    assert!(!refund_accepted(x), "partial refund");
    x.paid = original.clone();
    x.paid.asset = *if side == SIDE_BUY { market.mint } else { Mint::SOL }.asset.as_array();
    rebind(x);
    assert!(!refund_accepted(x), "substituted asset");
    x.paid = original.clone();
    x.paid.owner = UtxoOwner::new(
        SigningPubkey::new(0x53, payer.solana.to_bytes()),
        field(&payer.address.nullifier_pubkey),
    );
    rebind(x);
    assert!(!refund_accepted(x), "redirected payment");
    x.paid = original;
    rebind(x);
    assert_eq!(refund_statement(x), public);
    refund_relation(x);
}

#[test]
fn expired_buy_returns_all_sol() {
    exercise_refund(SIDE_BUY);
}

#[test]
fn expired_sell_returns_all_tokens() {
    exercise_refund(SIDE_SELL);
}
