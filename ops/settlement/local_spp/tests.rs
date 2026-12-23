use super::*;
use serde_json::{Value, json};

#[test]
fn accepts_current_rejects_stale_and_wrong_statement() {
    // Public statement fields of the deterministic Ghost proof fixtures.
    let controls = [
        (
            include_str!("current-transfer_ring_1_2.json"),
            include_str!("previous-transfer_ring_1_2.json"),
            "2320662496e10671da04b0faa9b9967d9d6ad6b06350ae224047acbd2687d03e",
        ),
        (
            include_str!("current-transfer_ring_2_4.json"),
            include_str!("previous-transfer_ring_2_4.json"),
            "1a8e5fd77b43acf1ea1ba5bf1677661f91f7d27c80f529df1be5340bbed9e257",
        ),
        (
            include_str!("current-transfer_ring_3_4.json"),
            include_str!("previous-transfer_ring_3_4.json"),
            "19fcc8f6eb228021f25949f8291d3fdfa6506c91a70a6569ca5ce17f30dc96d8",
        ),
        (
            include_str!("current-transfer_eddsa_ring_1_2.json"),
            include_str!("previous-transfer_eddsa_ring_1_2.json"),
            "02fe977c0741561fbd11b2fe8fa7bb73c9385a127c3b88115d203f0bf290d5a5",
        ),
    ];
    for (pin, (current, previous, field)) in CIRCUITS.iter().zip(controls) {
        let v: Value = serde_json::from_str(current).unwrap();
        assert_eq!(v["provingKeySha256"], pin.sha256);
        assert!(
            known_proving_keys().any(|(n, digest)| n == pin.name && hex(&digest) == pin.sha256)
        );
        let raw = Proof::from_gnark_json(current).unwrap();
        let stale = Proof::from_gnark_json(previous).unwrap();
        let mut statement =
            std::array::from_fn(|i| u8::from_str_radix(&field[i * 2..i * 2 + 2], 16).unwrap());
        pin.verify(raw, statement).unwrap();
        assert!(pin.verify(stale, statement).is_err());
        statement[31] ^= 1;
        assert!(pin.verify(raw, statement).is_err());
    }
}

#[test]
fn all_four_must_be_loaded_and_pinned() {
    let names = CIRCUITS
        .iter()
        .map(|p| p.name.trim_end_matches(".key"))
        .collect::<Vec<_>>();
    let mut health_body = json!({"status":"ok","indexed":false,"keys":names});
    health(&serde_json::to_vec(&health_body).unwrap()).unwrap();
    health_body["keys"][0] = json!(names[1]);
    assert!(health(&serde_json::to_vec(&health_body).unwrap()).is_err());
    let rows = CIRCUITS
        .iter()
        .map(|p| {
            json!({"name":p.name,"artifacts":[{
                "format":"gnark","sha256":p.sha256,"size":p.size,"url":"unused"
            }]})
        })
        .collect::<Vec<_>>();
    let catalog: ProverKeys = serde_json::from_value(json!({"keys":rows})).unwrap();
    check_catalog(&catalog).unwrap();
    for i in 0..4 {
        let mut altered = catalog.clone();
        altered.keys[i].artifacts[0].size += 1;
        assert!(check_catalog(&altered).is_err());
        let mut altered = catalog.clone();
        altered.keys[i].artifacts[0].sha256 = "ff".repeat(32);
        assert!(check_catalog(&altered).is_err());
        let mut altered = catalog.clone();
        altered.keys.push(catalog.keys[i].clone());
        assert!(check_catalog(&altered).is_err());
        let mut altered = catalog.clone();
        altered.keys.remove(i);
        assert!(check_catalog(&altered).is_err());
    }
}

#[test]
fn exact_routes_and_one_submission_only() {
    let get = Transport::new(None).unwrap();
    let health = HttpRequest::get(format!("{BASE}/health"));
    assert!(get.limit(&health).is_ok());
    for pin in &CIRCUITS {
        let single = Transport::new(Some(pin)).unwrap();
        let mut post = HttpRequest::post_json(format!("{BASE}{}", pin.route()), b"{}".to_vec());
        assert!(single.limit(&post).is_err());
        post.headers.insert("x-sync", "true".parse().unwrap());
        assert!(single.limit(&post).is_ok());
        assert!(get.limit(&post).is_err());
        assert!(single.limit(&health).is_err());
        for url in [
            "http://localhost:3001/prove/transfer_ring_1_2",
            "http://127.0.0.1:3001/prove",
            "https://unused.invalid/",
        ] {
            post.url = url.into();
            assert!(single.limit(&post).is_err());
        }
        post.url = format!("{BASE}{}", pin.route());
        single.used.store(true, Ordering::SeqCst);
        assert!(single.send(post).is_err());
    }
}
