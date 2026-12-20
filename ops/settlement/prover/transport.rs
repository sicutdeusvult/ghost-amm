use super::{BASE, Checked, Circuit, Duration, hex};
use reqwest::{
    Method, StatusCode,
    blocking::Client,
    header::{HeaderMap, HeaderValue},
};
use spr_api::{ApiError, BlockingHttpClient, HttpRequest, HttpResponse};
use spr_hasher::{Hasher, Sha256};
use std::sync::Mutex;

const SDK_POLICY: &str = "https://d3gbdb0egjwcw9.cloudfront.net/tee-policy/mainnet.json";
const RELAY_POLICY: &str = "https://privacycash.fun/api/tee-policy/tee-policy/mainnet.json";
const TICKET: &str = "https://privacycash.fun/api/proof-ticket";
const MAX_BYTES: usize = 1 << 20;
const MAX_WAIT: Duration = Duration::from_secs(65);

#[derive(Debug)]
enum Phase {
    Policy,
    Attestation,
    Catalog,
    Proof,
    Closed,
}

#[derive(Debug)]
struct Relay<C> {
    http: C,
    phase: Mutex<Phase>,
    route: Option<String>,
}

pub(super) fn relay(circuit: Option<&Circuit>) -> Checked<impl BlockingHttpClient + 'static> {
    // Never grant live proof access through the worker in a test build.
    if cfg!(test) {
        return Err("live prover disabled in tests");
    }
    let http = client_builder()
        .build()
        .map_err(|_| "prover transport unavailable")?;
    Ok(Relay::new(http, circuit))
}

fn client_builder() -> reqwest::blocking::ClientBuilder {
    Client::builder()
        .https_only(true)
        .no_proxy()
        .redirect(reqwest::redirect::Policy::none())
        .retry(reqwest::retry::never())
        .connect_timeout(Duration::from_secs(10))
        .timeout(MAX_WAIT)
}

// Opt-in metadata probe for CI egress policies. This version cannot acquire
// a ticket or dispatch a proof, even with a nonconforming SDK.
#[cfg(test)]
pub(super) fn probe() -> Checked<()> {
    super::authenticate(Relay::new(test_client()?, None)).map(drop)
}

#[cfg(test)]
fn test_client() -> Checked<Client> {
    let mut builder = client_builder();
    if let Ok(url) = std::env::var("HTTPS_PROXY") {
        builder = builder.proxy(reqwest::Proxy::https(url).map_err(|_| "test proxy")?);
    }
    if let Ok(path) = std::env::var("SSL_CERT_FILE") {
        let bytes = std::fs::read(path).map_err(|_| "test CA bundle")?;
        for cert in
            reqwest::Certificate::from_pem_bundle(&bytes).map_err(|_| "test root certificate")?
        {
            builder = builder.add_root_certificate(cert);
        }
    }
    builder.build().map_err(|_| "test client")
}

fn refused() -> ApiError {
    // Never propagate request bytes, response bodies, headers or URLs to logs.
    ApiError::ResponseLost("prover transport refused".into())
}

fn is_hex(s: &str) -> bool {
    s.bytes()
        .all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

fn hex32(s: &str) -> bool {
    s.len() == 64 && is_hex(s) && s.bytes().any(|b| b != b'0')
}

fn header<'a>(h: &'a HeaderMap, name: &str) -> &'a str {
    h.get(name)
        .and_then(|v| v.to_str().ok())
        .unwrap_or_default()
}

fn sealed(h: &HeaderMap) -> bool {
    header(h, "spr-tee") == "v1" && hex32(header(h, "spr-tee-enc"))
}

#[derive(serde::Deserialize)]
struct Permit {
    ticket: String,
}

impl<C: BlockingHttpClient> Relay<C> {
    fn new(http: C, circuit: Option<&Circuit>) -> Self {
        Self {
            http,
            phase: Mutex::new(Phase::Policy),
            route: circuit.map(Circuit::route),
        }
    }

    fn forward(
        &self,
        mut req: HttpRequest,
        limit: usize,
        encrypted: bool,
    ) -> Result<HttpResponse, ApiError> {
        let cap = req.body_limit.unwrap_or(limit).min(limit);
        req.body_limit = Some(cap);
        req.timeout = Some(req.timeout.unwrap_or(MAX_WAIT).min(MAX_WAIT));
        let res = self.http.send(req).map_err(|_| refused())?;
        if res.status != StatusCode::OK
            || res.body.is_empty()
            || res.body.len() > cap
            || (encrypted
                && (res.body.len() <= 16
                    || header(&res.headers, "spr-tee") != "v1"
                    || res.headers.get_all("spr-tee").iter().count() != 1))
        {
            return Err(refused());
        }
        Ok(res)
    }

    fn ticket(&self, route: &str, body: &[u8]) -> Result<HeaderValue, ApiError> {
        let digest = hex(&Sha256::hash(body).map_err(|_| refused())?);
        let payload = serde_json::json!({"route": route, "digest": digest});
        let req = HttpRequest::post_json(TICKET, payload.to_string().into_bytes())
            .with_timeout(Duration::from_secs(10));
        let res = self.forward(req, 512, false)?;
        let permit: Permit = serde_json::from_slice(&res.body).map_err(|_| refused())?;
        if !hex32(&permit.ticket) {
            return Err(refused());
        }
        let mut token = HeaderValue::from_str(&permit.ticket).map_err(|_| refused())?;
        token.set_sensitive(true);
        Ok(token)
    }
}

impl<C: BlockingHttpClient> BlockingHttpClient for Relay<C> {
    fn send(&self, mut req: HttpRequest) -> Result<HttpResponse, ApiError> {
        use Phase::*;
        // Consume before dispatch. Any exception, malformed SDK request,
        // queue, retry or re-attestation closes this entire session.
        let mut phase = self.phase.lock().map_err(|_| refused())?;
        let get = req.method == Method::GET && req.body.is_empty();
        let plain_get = get && req.headers.is_empty();
        let (next, answer) = match std::mem::replace(&mut *phase, Closed) {
            Policy if plain_get && req.url == SDK_POLICY => {
                req.url = RELAY_POLICY.into();
                (Attestation, self.forward(req, MAX_BYTES, false)?)
            }
            Attestation
                if plain_get
                    && req
                        .url
                        .strip_prefix(&format!("{BASE}/attestation?nonce="))
                        .is_some_and(hex32) =>
            {
                (Catalog, self.forward(req, MAX_BYTES, false)?)
            }
            Catalog
                if get
                    && req.url == format!("{BASE}/proving-keys")
                    && req.headers.len() == 3
                    && sealed(&req.headers) =>
            {
                let ciphertext = header(&req.headers, "spr-tee-ciphertext");
                if !(32..=8192).contains(&ciphertext.len())
                    || ciphertext.len() % 2 != 0
                    || !is_hex(ciphertext)
                {
                    return Err(refused());
                }
                (Proof, self.forward(req, MAX_BYTES, true)?)
            }
            Proof
                if req.method == Method::POST
                    && req.headers.len() == 4
                    && sealed(&req.headers)
                    && header(&req.headers, "x-sync") == "true"
                    && header(&req.headers, "content-type") == "application/octet-stream"
                    && (17..=MAX_BYTES).contains(&req.body.len()) =>
            {
                let route = self.route.as_deref().ok_or_else(refused)?;
                if req.url != format!("{BASE}{route}") {
                    return Err(refused());
                }
                let ticket = self.ticket(route, &req.body)?;
                req.headers.insert("x-proof-ticket", ticket);
                (Closed, self.forward(req, 16 * 1024, true)?)
            }
            _ => return Err(refused()),
        };
        *phase = next;
        Ok(answer)
    }
}

#[cfg(test)]
mod tests {
    include!("transport_tests.rs");
}

#[cfg(test)]
mod synthetic {
    include!("synthetic.rs");
}
