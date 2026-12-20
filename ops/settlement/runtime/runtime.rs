// Included only in the mainnet target. Authorizations use a private inherited
// channel. There is no network listener, fallback switch or cached approval file.
mod runtime {
    use super::*;
    use std::io::{Read, Write};
    use std::os::fd::FromRawFd;
    use std::os::unix::net::UnixStream;
    use std::sync::{Mutex, OnceLock};

    pub const RPC: &str = "https://api.mainnet-beta.solana.com/";
    pub const GENESIS: &str = "5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d";
    const MAX_BODY: u64 = 32 * 1024 * 1024;
    static CHANNEL: OnceLock<Mutex<UnixStream>> = OnceLock::new();

    pub fn response(http: &reqwest::blocking::Client, body: &str, id: u64) -> Result<Value, ()> {
        let r = http
            .post(RPC)
            .header("Content-Type", "application/json")
            .body(body.to_owned())
            .send()
            .map_err(|_| ())?;
        if r.status().as_u16() != 200 || r.url().as_str() != RPC {
            return Err(());
        }
        let mut bytes = Vec::new();
        r.take(MAX_BODY + 1)
            .read_to_end(&mut bytes)
            .map_err(|_| ())?;
        envelope(&bytes, id)
    }

    fn envelope(bytes: &[u8], id: u64) -> Result<Value, ()> {
        if bytes.len() as u64 > MAX_BODY {
            return Err(());
        }
        let v: Value = serde_json::from_slice(bytes).map_err(|_| ())?;
        if v["id"].as_u64() != Some(id)
            || v["jsonrpc"] != "2.0"
            || v.get("result").is_some() == v.get("error").is_some()
        {
            return Err(());
        }
        Ok(v)
    }

    fn connect() -> Mutex<UnixStream> {
        let fd: i32 = custody::setting("GHOST_CONTROL_FD").parse().unwrap();
        assert!(fd > 2);
        // SAFETY: F_DUPFD_CLOEXEC creates a new, exclusively owned fd. Remove
        // the inherited copy before spawning any proof tool.
        let copy = unsafe { libc::fcntl(fd, libc::F_DUPFD_CLOEXEC, 3) };
        assert!(copy >= 3);
        let channel = unsafe { UnixStream::from_raw_fd(copy) };
        channel.peer_addr().expect("private channel");
        assert_eq!(unsafe { libc::close(fd) }, 0);
        channel
            .set_read_timeout(Some(Duration::from_secs(65)))
            .unwrap();
        channel
            .set_write_timeout(Some(Duration::from_secs(5)))
            .unwrap();
        Mutex::new(channel)
    }

    fn ask(request: Value) -> bool {
        let mut channel = CHANNEL.get_or_init(connect).lock().unwrap();
        let data = serde_json::to_vec(&request).unwrap();
        assert!(data.len() <= 1024);
        channel
            .write_all(&(data.len() as u32).to_be_bytes())
            .unwrap();
        channel.write_all(&data).unwrap();
        let mut answer = [0u8; 1];
        channel
            .read_exact(&mut answer)
            .expect("supervisor unavailable");
        match answer[0] {
            1 => true,
            0 => false,
            _ => panic!("invalid supervisor response"),
        }
    }

    pub fn gate() {
        assert!(ask(json!(["check"])), "release unavailable");
    }

    pub fn window(slot: u64, first: u64, last: u64) {
        assert!(
            first > 0 && first <= slot && slot <= last && last - slot <= 32,
            "expired delivery"
        );
        assert!(ask(json!(["window", slot, last])), "release outside window");
    }

    pub fn in_scope(market: &Market, bps: u64) -> bool {
        market.solana == custody::market_for(&market.base)
            && market.solana == custody::public("GHOST_MARKET")
            && Pubkey::new_from_array(market.base) == custody::public("GHOST_MINT")
            && bps == custody::setting("GHOST_BPS").parse::<u64>().unwrap()
    }

    fn participant(order: &Order) -> String {
        hex(&Sha256::hashv(&[&order.pay.to_bytes()]).unwrap())
    }

    pub fn permit(market: &Market, row: &Row, slot: u64, subject: &[u8; 32]) -> bool {
        if !in_scope(market, row.bps) {
            return false;
        }
        match row.order {
            Some(order) => {
                // Charge all deposited SOL on buys and gross SOL before fees on sells.
                let amount = if row.op == BUY {
                    row.amount
                } else if row.op == SELL {
                    row.delta[2]
                } else {
                    return false;
                };
                ask(json!([
                    "fill",
                    slot,
                    hex(subject),
                    participant(&order),
                    amount,
                    order.expiry
                ]))
            }
            None if matches!(row.op, OPEN | CLAIM_PLATFORM | CLAIM_CREATOR) => {
                ask(json!(["maintenance", slot, row.window[1]]))
            }
            _ => false,
        }
    }

    pub fn refund(market: &Market, order: &Order, slot: u64, bps: u64) -> bool {
        in_scope(market, bps)
            && order.expiry < slot
            && ask(json!(["refund", slot, participant(order), order.expiry]))
    }

    pub fn start() {
        std::panic::set_hook(Box::new(|_| {
            eprintln!("worker stopped, reconciliation required")
        }));
        let args: Vec<_> = std::env::args().collect();
        if args.len() == 2 && args[1] == "--check-helius" {
            if let Err(code) = helius::preflight() {
                eprintln!("Helius preflight failed {code}");
                std::process::exit(2)
            }
            println!("Helius v1 policy and key catalog verified. No proofs submitted.");
            return;
        }
        assert!(std::env::var_os("GHOST_TEST_GENESIS").is_none());
        assert!(
            args.len() == 17
                && args[7] == RPC
                && args[8] == "now"
                && args[14] == "helius-v1"
                && args[16] == "names"
        );
        assert_eq!(
            custody::market_for(&custody::public("GHOST_MINT").to_bytes()),
            custody::public("GHOST_MARKET")
        );
        gate();
        helius::preflight().expect("unverified hosted prover");
        gate();
        serve()
    }

    #[cfg(test)]
    mod tests {
        use super::*;
        #[test]
        #[ignore = "requires offline Python supervisor fixture"]
        fn supervised_round_trip() {
            gate();
            let payee = "ab".repeat(32);
            let request = json!(["fill", 104, "cd".repeat(32), payee, 7, 147]);
            assert!(ask(request.clone()));
            assert!(ask(request));
            assert!(!ask(json!(["fill", 104, "ef".repeat(32), payee, 6, 147])));
            assert!(!ask(json!([
                "fill",
                104,
                "ef".repeat(32),
                "aa".repeat(32),
                1,
                147
            ])));
            assert!(ask(json!(["refund", 104, payee, 103])));
            window(104, 103, 116);
        }
        #[test]
        fn rpc_matches_request() {
            let v = br#"{"jsonrpc":"2.0","id":9,"result":null}"#;
            assert!(envelope(v, 9).is_ok());
            assert!(envelope(v, 8).is_err());
            assert!(envelope(br#"{"jsonrpc":"2.0","id":9,"result":null,"error":{}}"#, 9).is_err());
            assert!(envelope(br#"{"jsonrpc":"1.0","id":9,"result":null}"#, 9).is_err());
        }
        #[test]
        fn expiry_fails_before_approval() {
            for (slot, first, last) in [(12, 13, 15), (16, 13, 15), (10, 10, 43)] {
                assert!(std::panic::catch_unwind(|| window(slot, first, last)).is_err())
            }
            assert!(CHANNEL.get().is_none())
        }
    }
}
