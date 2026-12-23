// Production uses only the root-managed Unix socket. A separate binary with
// the seeded identity can reach loopback in an isolated network namespace.
use reqwest::{Method, StatusCode, blocking::Client};
use spr_api::{ApiError, BlockingHttpClient, HttpRequest, HttpResponse};
use std::sync::atomic::{AtomicBool, Ordering};

const BASE: &str = "http://127.0.0.1:3001";
const TIMEOUT: Duration = Duration::from_secs(90);
const MAX_INPUT: usize = 2 * 1024 * 1024;

#[derive(Debug)]
struct Transport {
    client: Client,
    route: Option<String>,
    used: AtomicBool,
}

fn refused() -> ApiError {
    ApiError::ResponseLost("local proof request refused".into())
}

fn client(path: Option<&'static str>) -> Checked<Client> {
    let builder = Client::builder()
        .no_proxy()
        .redirect(reqwest::redirect::Policy::none())
        .retry(reqwest::retry::never())
        .connect_timeout(Duration::from_secs(3))
        .timeout(TIMEOUT);
    let builder = if let Some(socket) = path {
        builder.unix_socket(socket)
    } else {
        builder
    };
    builder
        .build()
        .map_err(|_| "local prover transport unavailable")
}

impl Transport {
    fn new(route: Option<&Circuit>) -> Checked<Self> {
        Ok(Self {
            client: client(super::LOCAL_SPP_SOCKET)?,
            route: route.map(Circuit::route),
            used: AtomicBool::new(false),
        })
    }

    fn limit(&self, req: &HttpRequest) -> Result<usize, ApiError> {
        let path = req.url.strip_prefix(BASE).ok_or_else(refused)?;
        match &self.route {
            None if req.method == Method::GET && req.body.is_empty() && req.headers.is_empty() => {
                match path {
                    "/health" => Ok(4096),
                    "/proving-keys" => Ok(512 * 1024),
                    _ => Err(refused()),
                }
            }
            Some(expected)
                if req.method == Method::POST
                    && path == expected
                    && req.headers.len() == 2
                    && req.headers.get("x-sync").is_some_and(|v| v == "true")
                    && req
                        .headers
                        .get("content-type")
                        .is_some_and(|v| v == "application/json")
                    && (1..=MAX_INPUT).contains(&req.body.len()) =>
            {
                Ok(16 * 1024)
            }
            _ => Err(refused()),
        }
    }
}

impl BlockingHttpClient for Transport {
    fn send(&self, mut req: HttpRequest) -> Result<HttpResponse, ApiError> {
        let limit = self.limit(&req)?;
        // New transport per operation. Even SDK retries cannot resend a witness.
        if self.used.swap(true, Ordering::SeqCst) {
            return Err(refused());
        }
        req.timeout = Some(TIMEOUT);
        req.body_limit = Some(limit);
        let response = BlockingHttpClient::send(&self.client, req).map_err(|_| refused())?;
        if response.status != StatusCode::OK
            || response.body.is_empty()
            || response.body.len() > limit
        {
            return Err(refused());
        }
        Ok(response)
    }
}

fn session(route: Option<&Circuit>) -> Checked<ProverClient> {
    Ok(
        ProverClient::with_client(BASE.to_owned(), Transport::new(route)?)
            .with_proof_timeout(TIMEOUT),
    )
}

fn health(data: &[u8]) -> Checked<()> {
    let v: serde_json::Value = serde_json::from_slice(data).map_err(|_| "invalid health")?;
    let keys = v["keys"].as_array().ok_or("no keys loaded")?;
    if v["status"] != "ok"
        || v["indexed"] != false
        || keys.len() != CIRCUITS.len()
        || !CIRCUITS
            .iter()
            .all(|pin| keys.iter().any(|k| k == pin.name.trim_end_matches(".key")))
    {
        return Err("wrong local proving routes");
    }
    Ok(())
}

pub(super) fn preflight() -> Checked<()> {
    let status = Transport::new(None)?
        .send(HttpRequest::get(format!("{BASE}/health")))
        .map_err(|_| "local health unavailable")?;
    health(&status.body)?;
    let catalog = session(None)?
        .check_proving_keys()
        .map_err(|_| "wrong local key catalog")?;
    check_catalog(&catalog)
}
