//! V54B: the GHOST service as a program of its own. It shares its first part with any client of GHOST (wire formats,
//! notes, relations, provers); its second is its own client for a node of the ledger; its third is its front door;
//! its fourth is the service. Synthetic keys; never deploy.
#![allow(dead_code,unused_imports)]
include!("../core.rs");
include!("../node.rs");
include!("../door.rs");
include!("../service.rs");
fn main(){serve()}
