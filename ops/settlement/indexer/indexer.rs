// Staged into the production worker. The caller authenticates the pool owner, account
// address and Solana bank. This module checks the account contents and binds the entire
// indexer answer to the newest indexed nullifier root at that bank. The pool still
// enforces replay protection for nullifiers in its pending on-chain queue.
use reqwest::blocking::Client;
use serde::Deserialize;
use spr_api::{GetNonInclusionProofsRequest, GetNonInclusionProofsResponse, Hash};
use spr_client::{MerkleContext, NULLIFIER_TREE_HEIGHT, NonInclusionProof};
use spr_hasher::{Hasher, Poseidon};
use spr_interface::{pda, state::discriminator::TREE_ACCOUNT_DISCRIMINATOR};
use spr_tree::TreeAccount;
use std::io::Read;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

const RELAY: &str = "https://privacycash.fun/api/helius/v1/spr/getNonInclusionProofs";
const LIMIT: usize = 16 * 1024;
const SLOT_SPREAD: u64 = 64;
const STALE: &str = "indexer_context_out_of_range";
const TREE: &str = "indexer_invalid_ledger_tree";
const INVALID: &str = "indexer_invalid_proof";
const RESPONSE: &str = "indexer_invalid_response";
const UNAVAILABLE: &str = "indexer_unavailable";
type Word = [u8; 32];
type Checked<T> = Result<T, &'static str>;

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Reply {
    jsonrpc: String,
    id: u64,
    result: GetNonInclusionProofsResponse,
}

struct Snapshot {
    root: Word,
    index: u16,
    sequence: u64,
    next: u64,
}

fn snapshot(data: &[u8]) -> Checked<Snapshot> {
    if data.len() != TreeAccount::account_size() {
        return Err(TREE);
    }
    let mut bytes = data.to_vec();
    let mut account =
        TreeAccount::from_bytes(&mut bytes, pda::tree(0).to_bytes()).map_err(|_| TREE)?;
    if account.tree_id() != 0
        || account.discriminator() != TREE_ACCOUNT_DISCRIMINATOR
        || account.state() != spr_tree::INITIALIZED
    {
        return Err(TREE);
    }
    let n = account.nullifier_tree();
    let index = u16::try_from(n.get_root_index()).map_err(|_| TREE)?;
    let root = n.root_by_index(index).ok_or(TREE)?;
    if n.height as usize != NULLIFIER_TREE_HEIGHT
        || n.capacity != 1 << NULLIFIER_TREE_HEIGHT
        || !(1..=n.capacity).contains(&n.next_index)
        || n.next_index > n.queue_next_index
        || n.sequence_number.checked_mul(n.zkp_batch_size) != Some(n.next_index - 1)
        || n.sequence_number % n.root_history.roots.len() as u64 != u64::from(index)
        || spr_circuit::from_bytes(&root).is_err()
    {
        return Err(TREE);
    }
    Ok(Snapshot {
        root,
        index,
        sequence: n.sequence_number,
        next: n.next_index,
    })
}

fn request(asked: &[Word]) -> Checked<Vec<u8>> {
    if !(1..=3).contains(&asked.len())
        || asked.iter().enumerate().any(|(i, n)| {
            *n == [0; 32] || spr_circuit::from_bytes(n).is_err() || asked[..i].contains(n)
        })
    {
        return Err("indexer_invalid_request");
    }
    let params = GetNonInclusionProofsRequest {
        tree_account: pda::tree(0).to_bytes().into(),
        leaves: asked.iter().copied().map(Hash).collect(),
    };
    serde_json::to_vec(&serde_json::json!({
        "jsonrpc": "2.0", "id": 1, "method": "getNonInclusionProofs", "params": params
    }))
    .map_err(|_| "indexer_invalid_request")
}

fn client_builder() -> reqwest::blocking::ClientBuilder {
    Client::builder()
        .https_only(true)
        .no_proxy()
        .redirect(reqwest::redirect::Policy::none())
        .retry(reqwest::retry::never())
        .connect_timeout(Duration::from_secs(4))
        .timeout(Duration::from_secs(10))
}

fn fetch(client: &Client, request: Vec<u8>) -> Checked<Vec<u8>> {
    let reply = client
        .post(RELAY)
        .header("Content-Type", "application/json")
        .body(request)
        .send()
        .map_err(|_| UNAVAILABLE)?;
    if reply.status() != reqwest::StatusCode::OK
        || reply
            .content_length()
            .is_some_and(|size| size > LIMIT as u64)
    {
        return Err(UNAVAILABLE);
    }
    let mut body = Vec::new();
    reply
        .take((LIMIT + 1) as u64)
        .read_to_end(&mut body)
        .map_err(|_| UNAVAILABLE)?;
    Ok(body)
}

fn pair(left: &Word, right: &Word) -> Checked<Word> {
    Poseidon::hashv(&[left, right]).map_err(|_| INVALID)
}

fn proof(
    p: spr_api::NonInclusionProof,
    asked: &Word,
    tree: &Snapshot,
) -> Checked<NonInclusionProof> {
    let address = pda::tree(0).to_bytes();
    if p.merkle_context.tree.0.to_bytes() != address
        || p.merkle_context.tree_type != 2
        || p.leaf.0 != *asked
        || p.low_element.0 >= *asked
        || *asked >= p.high_element.0
        || p.root.0 != tree.root
        || p.root_index != tree.index
        || p.root_seq != tree.sequence
        || p.low_element_index >= tree.next
        || p.high_element_index >= tree.next
        || (p.low_element_index == p.high_element_index && tree.next != 1)
        || p.path.len() != NULLIFIER_TREE_HEIGHT
        || spr_circuit::from_bytes(&p.low_element.0).is_err()
        || spr_circuit::from_bytes(&p.high_element.0).is_err()
    {
        return Err(INVALID);
    }
    // The leaf commits both values. The high index is bounded SDK metadata,
    // never an authenticated address or an input to a spending decision.
    let mut node = pair(&p.low_element.0, &p.high_element.0)?;
    for (level, sibling) in p.path.iter().enumerate() {
        spr_circuit::from_bytes(&sibling.0).map_err(|_| INVALID)?;
        node = if (p.low_element_index >> level) & 1 == 0 {
            pair(&node, &sibling.0)?
        } else {
            pair(&sibling.0, &node)?
        };
    }
    if node != tree.root {
        return Err(INVALID);
    }
    Ok(NonInclusionProof {
        leaf: *asked,
        merkle_context: MerkleContext {
            tree_type: 2,
            tree: address.into(),
        },
        path: p.path.into_iter().map(|hash| hash.0).collect(),
        low_element: p.low_element.0,
        low_element_index: p.low_element_index,
        high_element: p.high_element.0,
        high_element_index: p.high_element_index,
        root: tree.root,
        root_index: tree.index,
        root_seq: tree.sequence,
    })
}

fn verify(
    asked: &[Word],
    tree: &Snapshot,
    slot: u64,
    now: i64,
    body: &[u8],
) -> Checked<Vec<NonInclusionProof>> {
    if body.len() > LIMIT {
        return Err(RESPONSE);
    }
    let reply: Reply = serde_json::from_slice(body).map_err(|_| RESPONSE)?;
    if reply.jsonrpc != "2.0" || reply.id != 1 || reply.result.proofs.len() != asked.len() {
        return Err(RESPONSE);
    }
    let ctx = reply.result.context;
    if ctx.slot == 0
        || ctx.slot.abs_diff(slot) > SLOT_SPREAD
        || !(-20..=120).contains(&now.saturating_sub(ctx.block_time))
    {
        return Err(STALE);
    }
    reply
        .result
        .proofs
        .into_iter()
        .zip(asked)
        .map(|(p, n)| proof(p, n, tree))
        .collect()
}

fn clock() -> Checked<i64> {
    let now = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|_| STALE)?;
    i64::try_from(now.as_secs()).map_err(|_| STALE)
}

// A failed read yields no witnesses. There is no cache, secondary URL, empty-tree
// fallback or retry with the previous snapshot. On the next turn the service reads
// the account and requests the whole batch again.
pub fn absence(asked: &[Word], tree_data: &[u8], slot: u64) -> Checked<Vec<NonInclusionProof>> {
    if slot == 0 {
        return Err(STALE);
    }
    let tree = snapshot(tree_data)?;
    let request = request(asked)?;
    let client = client_builder().build().map_err(|_| UNAVAILABLE)?;
    let body = fetch(&client, request)?;
    verify(asked, &tree, slot, clock()?, &body)
}

#[cfg(test)]
mod tests {
    use super::*;
    use base64::Engine;
    use serde_json::{Value, json};

    const INPUTS: [Word; 3] = [[1; 32], [2; 32], [3; 32]];

    const SLOT: u64 = 483_736_811;
    const NOW: i64 = 1_797_755_871;

    // Build a real indexed tree using SPR's reference implementation. One complete
    // batch has landed, and the previous (empty) root remains in history position 0.
    fn fixture() -> (Vec<u8>, Value) {
        use num_bigint::BigUint;
        use spr_merkle_tree::indexed::IndexedMerkleTree;
        use spr_transaction::instructions::transact::BN254_MODULUS_DEC;
        use spr_tree::{NullifierTreeInitParams, UTXO_TREE_HEIGHT};
        use std::sync::OnceLock;
        static FIXTURE: OnceLock<(Vec<u8>, Value)> = OnceLock::new();
        FIXTURE.get_or_init(|| {
            let addr = pda::tree(0).to_bytes();
            let mut data = vec![0; TreeAccount::account_size()];
            let mut tree = TreeAccount::init(
                &mut data, TREE_ACCOUNT_DISCRIMINATOR, UTXO_TREE_HEIGHT as u8, addr, 0,
                NullifierTreeInitParams {
                    input_queue_batch_size: 1000, input_queue_zkp_batch_size: 10,
                    height: NULLIFIER_TREE_HEIGHT as u32,
                },
                Default::default(),
            ).unwrap();
            let max = BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(), 10).unwrap() - 1u32;
            let mut indexed = IndexedMerkleTree::<Poseidon, usize>::new_with_next_value(NULLIFIER_TREE_HEIGHT, 0, max).unwrap();
            let n = tree.nullifier_tree();
            assert_eq!(n.get_root(), Some(indexed.root()));
            for x in 1..=10 {
                let mut value = [0; 32];
                value[0] = x;
                indexed.append(&BigUint::from_bytes_be(&value)).unwrap();
            }
            n.root_history.roots[1] = indexed.root();
            n.root_history.current_index = 2;
            n.sequence_number = 1;
            n.next_index = 11;
            n.queue_next_index = 14;
            let proofs = INPUTS.map(|leaf| {
                let w = indexed.get_non_inclusion_proof(&BigUint::from_bytes_be(&leaf)).unwrap();
                spr_api::NonInclusionProof {
                    leaf: Hash(leaf), merkle_context: spr_api::MerkleContext{tree:addr.into(),tree_type:2},
                    path: w.merkle_proof.into_iter().map(Hash).collect(),
                    low_element: Hash(w.leaf_lower_range_value), low_element_index: w.leaf_index as u64,
                    high_element: Hash(w.leaf_higher_range_value), high_element_index: w.next_index as u64,
                    root: Hash(w.root), root_seq:1, root_index:1,
                }
            });
            (data, json!({"jsonrpc":"2.0","id":1,"result":{"context":{"blockTime":NOW,"slot":SLOT},"proofs":proofs}}))
        }).clone()
    }

    fn check(reply: &Value) -> Checked<Vec<NonInclusionProof>> {
        let data = fixture().0;
        verify(
            &INPUTS,
            &snapshot(&data)?,
            SLOT,
            NOW,
            &serde_json::to_vec(reply).unwrap(),
        )
    }

    #[test]
    fn bounded_request_has_only_tree_and_unique_inputs() {
        let msg: Value = serde_json::from_slice(&request(&INPUTS).unwrap()).unwrap();
        assert_eq!(
            msg,
            json!({"id":1,"jsonrpc":"2.0","method":"getNonInclusionProofs","params":{
                "treeAccount":"777pvSGe5LaBd9nCczvE2FXEauiwtfGJ5XRpjKyniGor",
                "leaves":INPUTS.map(Hash)
            }})
        );
        for batch in [
            vec![],
            vec![[0; 32]],
            vec![[255; 32]],
            vec![INPUTS[0]; 2],
            vec![[1; 32]; 4],
        ] {
            assert!(request(&batch).is_err());
        }
    }

    #[test]
    fn populated_tree_all_supported_arities() {
        let (data, reply) = fixture();
        let tree = snapshot(&data).unwrap();
        for count in 1..=3 {
            let mut r = reply.clone();
            r["result"]["proofs"]
                .as_array_mut()
                .unwrap()
                .truncate(count);
            let batch = verify(
                &INPUTS[..count],
                &tree,
                SLOT,
                NOW,
                &serde_json::to_vec(&r).unwrap(),
            )
            .unwrap();
            assert_eq!(
                batch.iter().map(|p| p.leaf).collect::<Vec<_>>(),
                INPUTS[..count]
            );
            assert!(
                batch
                    .iter()
                    .all(|p| p.root == tree.root && p.root_seq == 1 && p.root_index == 1)
            );
        }
    }

    #[test]
    fn incomplete_read_discards_whole_batch_then_recovers() {
        let (data, good) = fixture();
        let tree = snapshot(&data).unwrap();
        let mut partial = good.clone();
        partial["result"]["proofs"].as_array_mut().unwrap().pop();
        assert_eq!(check(&partial), Err(RESPONSE));
        let mut body = serde_json::to_vec(&good).unwrap();
        body.pop();
        assert_eq!(verify(&INPUTS, &tree, SLOT, NOW, &body), Err(RESPONSE));
        let mut swapped = good.clone();
        swapped["result"]["proofs"]
            .as_array_mut()
            .unwrap()
            .swap(1, 2);
        assert_eq!(check(&swapped), Err(INVALID));
        let mut bad = good.clone();
        bad["result"]["proofs"][2]["path"][39] = json!(Hash([1; 32]));
        assert_eq!(check(&bad), Err(INVALID));
        assert_eq!(check(&good).unwrap().len(), 3);
    }

    #[test]
    fn rejects_wrong_rpc_envelope_and_unbounded_input() {
        let (data, good) = fixture();
        let tree = snapshot(&data).unwrap();
        for (field, value) in [
            ("id", json!(2)),
            ("jsonrpc", json!("1.0")),
            ("error", json!(null)),
        ] {
            let mut bad = good.clone();
            bad[field] = value;
            assert_eq!(check(&bad), Err(RESPONSE));
        }
        let duplicated = good.to_string().replacen('{', r#"{"id":1,"#, 1);
        assert_eq!(
            verify(&INPUTS, &tree, SLOT, NOW, duplicated.as_bytes()),
            Err(RESPONSE)
        );
        let mut body = serde_json::to_vec(&good).unwrap();
        body.resize(LIMIT + 1, b' ');
        assert_eq!(verify(&INPUTS, &tree, SLOT, NOW, &body), Err(RESPONSE));
    }

    #[test]
    fn rejects_stale_slot_and_clock_skew() {
        for (key, value) in [
            ("slot", json!(SLOT - SLOT_SPREAD - 1)),
            ("slot", json!(SLOT + SLOT_SPREAD + 1)),
            ("blockTime", json!(NOW - 121)),
            ("blockTime", json!(NOW + 21)),
            ("blockTime", json!(i64::MIN)),
        ] {
            let mut bad = fixture().1;
            bad["result"]["context"][key] = value;
            assert_eq!(check(&bad), Err(STALE));
        }
    }

    #[test]
    fn rejects_mixed_trees_indices_ranges_and_noncanonical_siblings() {
        for (path, value) in [
            ("/merkleContext/treeType", json!(0)),
            ("/merkleContext/tree", json!(Hash([1; 32]))),
            ("/rootIndex", json!(0)),
            ("/rootSeq", json!(2)),
            ("/root", json!(Hash([2; 32]))),
            ("/lowElement", json!(Hash(INPUTS[0]))),
            ("/highElement", json!(Hash(INPUTS[0]))),
            ("/lowElementIndex", json!(1u64 << 40)),
            ("/highElementIndex", json!(11)),
            ("/path", json!([])),
            ("/path/0", json!(Hash([255; 32]))),
        ] {
            let mut bad = fixture().1;
            *bad["result"]["proofs"][0].pointer_mut(path).unwrap() = value;
            assert_eq!(check(&bad), Err(INVALID), "{path}");
        }
    }

    #[test]
    fn invalid_or_paused_account_fails_before_network() {
        let data = fixture().0;
        assert_eq!(absence(&INPUTS, &data[1..], SLOT), Err(TREE));
        assert_eq!(absence(&INPUTS, &data, 0), Err(STALE));
        for (index, value) in [(0, 0), (1, spr_tree::PAUSED), (1, 0), (2, 1)] {
            let mut bad = data.clone();
            bad[index] = value;
            assert_eq!(absence(&INPUTS, &bad, SLOT), Err(TREE));
        }
        let mut corrupt = data;
        let mut tree = TreeAccount::from_bytes(&mut corrupt, pda::tree(0).to_bytes()).unwrap();
        tree.nullifier_tree().sequence_number = u64::MAX;
        assert_eq!(absence(&INPUTS, &corrupt, SLOT), Err(TREE));
    }

    // Restricted CI machines may need an outbound proxy and its trust bundle for
    // this public synthetic probe. Neither path is compiled into the worker.
    fn synthetic_client() -> Checked<Client> {
        let mut builder = client_builder()
            .connect_timeout(Duration::from_secs(9))
            .timeout(Duration::from_secs(18));
        if let Ok(url) = std::env::var("HTTPS_PROXY") {
            builder = builder.proxy(reqwest::Proxy::https(url).map_err(|_| "test_proxy")?);
        }
        if let Ok(path) = std::env::var("SSL_CERT_FILE") {
            let bundle = std::fs::read(path).map_err(|_| "test_bundle")?;
            for cert in
                reqwest::Certificate::from_pem_bundle(&bundle).map_err(|_| "test_certificate")?
            {
                builder = builder.add_root_certificate(cert);
            }
        }
        builder.build().map_err(|_| "test_tls")
    }

    fn bank(client: &Client, url: &str) -> Checked<(u64, Snapshot)> {
        let rpc = |method: &str, params: Value| -> Checked<Value> {
            let msg = json!({"jsonrpc":"2.0","id":1,"method":method,"params":params});
            let response = client
                .post(url)
                .header("Content-Type", "application/json")
                .body(msg.to_string())
                .send()
                .map_err(|_| "rpc_unavailable")?;
            if response.status() != reqwest::StatusCode::OK {
                return Err("rpc_status");
            }
            let mut raw = Vec::new();
            response
                .take(65537)
                .read_to_end(&mut raw)
                .map_err(|_| "rpc_read")?;
            if raw.len() > 65536 {
                return Err("rpc_limit");
            }
            let mut r: Value = serde_json::from_slice(&raw).map_err(|_| "rpc_body")?;
            if r["jsonrpc"] != "2.0" || r["id"] != 1 || r.get("error").is_some() {
                return Err("rpc_response");
            }
            Ok(r["result"].take())
        };
        if rpc("getGenesisHash", json!([]))? != "5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d" {
            return Err("mainnet_identity");
        }
        let response = rpc(
            "getMultipleAccounts",
            json!([
                [pda::tree(0).to_string()], {"commitment":"finalized","encoding":"base64"}
            ]),
        )?;
        let slot = response["context"]["slot"].as_u64().ok_or("rpc_slot")?;
        let [account] = response["value"].as_array().ok_or("rpc_value")?.as_slice() else {
            return Err("rpc_count");
        };
        if account["owner"] != "ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW"
            || account["executable"] != false
            || account["data"][1] != "base64"
        {
            return Err("pool_identity");
        }
        let data = base64::engine::general_purpose::STANDARD
            .decode(account["data"][0].as_str().ok_or("tree_body")?)
            .map_err(|_| "tree_encoding")?;
        let stamp = rpc("getBlockTime", json!([slot]))?
            .as_i64()
            .ok_or("rpc_time")?;
        if !(-20..=120).contains(&clock()?.saturating_sub(stamp)) {
            return Err("rpc_stale");
        }
        Ok((slot, snapshot(&data)?))
    }

    #[test]
    #[ignore = "read-only public RPC and synthetic Helius indexer probe"]
    fn live_synthetic_indexer() -> Checked<()> {
        let client = synthetic_client()?;
        let ((a, left), (b, right), body) = std::thread::scope(|s| -> Checked<_> {
            let one = s.spawn(|| bank(&client, "https://api.mainnet-beta.solana.com/"));
            let two = s.spawn(|| bank(&client, "https://solana-rpc.publicnode.com/"));
            let body = fetch(&client, request(&INPUTS)?)?;
            Ok((
                one.join().map_err(|_| "rpc_1")??,
                two.join().map_err(|_| "rpc_2")??,
                body,
            ))
        })?;
        if a.abs_diff(b) > SLOT_SPREAD || left.next != right.next || left.next <= 1 {
            return Err("inconsistent_banks");
        }
        let proofs = verify(&INPUTS, &left, a, clock()?, &body)?;
        verify(&INPUTS, &right, b, clock()?, &body)?;
        println!(
            "synthetic_proofs={} finalized_slots={a},{b} depth={} root_index={} sequence={} next_index={}",
            proofs.len(),
            NULLIFIER_TREE_HEIGHT,
            left.index,
            left.sequence,
            left.next
        );
        Ok(())
    }
}
