"""Build the mainnet target from the pinned worker without changing the validator target."""
import argparse
import json
from pathlib import Path
import runpy
import shutil
import sys

HERE = Path(__file__).resolve().parent
OPS = HERE.parent
ROOT = OPS.parents[1]
sys.path.insert(0, str(ROOT / 'tools/proof-review'))
import worker_control


def replace(text, old, new, count=1):
    if text.count(old) != count:
        raise ValueError(f'changed worker source at {old[:45]!r}')
    return text.replace(old, new)


def section(text, first, last, new):
    start = text.index(first)
    return replace(text, text[start:text.index(last, start)], new)


def stage(dest, *, local_inputs=None):
    if dest.exists() or dest.is_symlink() or dest.is_relative_to(ROOT):
        raise ValueError('choose a new path outside the source checkout')
    worker_control.stage_sources(ROOT, dest)
    src = dest / 'engine/host/src'
    target = json.loads((dest / 'deployments/mainnet/constants.json').read_bytes())
    ring = ','.join(map(str, bytes.fromhex(target['id'])))
    core = src / 'core.rs'
    core.write_text(replace(core.read_text(), 'const RING:[u8;32]=[84;32];',
                            f'const RING:[u8;32]=[{ring}];'))
    runpy.run_path(str(OPS / 'custody/stage.py'))['stage'](src)
    if local_inputs is None:
        runpy.run_path(str(OPS / 'prover/stage.py'))['stage'](src)
    else:
        runpy.run_path(str(OPS / 'local_spp/stage.py'))['stage'](src, *local_inputs, seeded=False)
    manifest = src.parent / 'Cargo.toml'
    manifest.write_text(replace(manifest.read_text(), '[package]', '[package]\nautotests = false'))
    for source in (HERE / 'runtime.rs', OPS / 'indexer/indexer.rs'):
        shutil.copyfile(source, src / source.name)

    # The only transaction path in the staged node is the durable, single-shot delivery.
    delivery = src / 'delivery.rs'
    code = section(delivery.read_text(), '        let s = std::env::var("GHOST_TEST_GENESIS")',
                   '    pub fn root()', '''        runtime::GENESIS.to_owned()
    }
''')
    code = section(code, '        let port = self', '        let genesis = delivery::genesis();',
                   '''        assert_eq!(self.url, runtime::RPC);
        runtime::gate();
''')
    code = replace(code, '        let name = bs58::encode(sig).into_string();',
                   '''        runtime::window(self.slot(), first, last);
        let name = bs58::encode(sig).into_string();''')
    code = replace(code, 'let data = serde_json::to_vec(record).expect("encode intent");',
                   '''let mut canonical = record.clone();
            canonical.sort_all_objects();
            let data = serde_json::to_vec(&canonical).expect("encode intent");''')
    delivery.write_text(code)
    node = src / 'node.rs'
    code = section(node.read_text(), '        let b=reqwest::blocking::Client::builder()', '        Node{url:',
                   '''        assert_eq!(url, runtime::RPC);
        let b=reqwest::blocking::Client::builder().timeout(Duration::from_secs(12))
            .no_proxy().https_only(true).retry(reqwest::retry::never())
            .redirect(reqwest::redirect::Policy::none());
''')
    code = section(code, '            let (status,text)=match self.http', '            if let Some(e)=v.get("error")',
                   '''            let mut v=match runtime::response(&self.http,&body,self.asked) {
                Ok(v)=>v,
                Err(())=>{last=silent("invalid RPC response".into());continue}
            };
''')
    code = replace(code, 'if a.is_null(){return (at,None)}', '''if a.is_null(){return (at,None)}
        assert_eq!(a["executable"],json!(false));
        if *key==env().tree {assert_eq!(b58_32(&a["owner"]),Some(env().spp.to_bytes()))}''')
    if 'self.call("sendTransaction"' in code or 'skipPreflight' in code:
        raise ValueError('unexpected legacy delivery path')
    node.write_text(code)

    service = src / 'service.rs'
    code = section(service.read_text(), '    /// That the nullifiers', '    fn spends(',
                   '''    fn absent(&mut self,inputs:&[WalletUtxo],tree_data:&[u8])->Result<Vec<NonInclusionProof>,Fault>{
        let asked:Vec<[u8;32]>=inputs.iter().map(|n|n.nullifier).collect();
        ghost_indexer::absence(&asked,tree_data,self.at).map_err(|why|Fault::Failed(why.to_string()))
    }
''')
    code = section(code, '    let (node_at,indexer_at)=', '    let mut s=Service::new',
                   '''    let node_at=runtime::RPC;
    let indexer=None;let asks=true;
''')
    code = replace(code, '    assert!(indexer_at.is_none(),"isolated ledger does not use a remote indexer");',
                   f'''    assert_eq!(hex(&le(field(&s.platform.owner_hash().unwrap()))),"{target['platform']}");
    assert!(hex(&s.me.address.to_bytes())==custody::setting("GHOST_ENGINE_SERVICE_ADDRESS"));''')
    code = replace(code, 'path.starts_with("/tmp")', 'path.starts_with("/run")')
    code = replace(code, '        let public=statement(&op.app);',
                   '''        if !runtime::permit(&market,row,slot,subject) {return Err(Fault::Refused)}
        let public=statement(&op.app);''')
    code = replace(code, '        let public=refund_statement(&r.app);',
                   '''        if !runtime::refund(&market,&order,slot,self.listings[self.book[i].listing].bps){
            return Err(Fault::Refused)
        }
        let public=refund_statement(&r.app);''')
    code = replace(code, 's.begin(&mut link,&a[8]);', '''s.begin(&mut link,&a[8]);
    assert!(link.account(&custody::public("GHOST_MARKET")).is_none(), "historical market requires replay");''')
    code = replace(code, '        let packet = custody::request(ix, &recent, market, last)?;',
                   '''        runtime::window(self.node.slot(), 1, last);
        let packet = custody::request(ix, &recent, market, last)?;''')
    code = replace(code, 'let l=self.book[i].listing;if self.set_aside',
                   '''let l=self.book[i].listing;
            if !runtime::in_scope(&self.listings[l].market, self.listings[l].bps){continue}
            if self.set_aside''')
    code = replace(code, '        self.prepare(link,l,&open_row(', '        let opening=self.prepare(link,l,&open_row(')
    code = replace(code, 'this opening".to_string(),Fault::Failed(why)=>why})',
                   '''this opening".to_string(),Fault::Failed(why)=>why})?;
        runtime::window(link.slot(),slot,slot+32);
        Ok(opening)''')
    code = replace(code, 'let d=prove_ring(&self.prover,', 'runtime::gate();let d=prove_ring(&self.prover,', 2)
    code = replace(code, '    println!("READY door={door} wallet={} address={}",hex(custody::payer().as_ref()),hex(&s.me.address.to_bytes()));',
                   '    println!("READY");')
    service.write_text(code)
    main = src / 'bin/ghost-service.rs'
    code = section(main.read_text(), '//! V54B:', '#![allow', '// Mainnet candidate. Supervised starts only.\n')
    code = replace(code, 'fn main(){serve()}', '''mod ghost_indexer { include!("../indexer.rs"); }
include!("../runtime.rs");
fn main(){runtime::start()}''')
    main.write_text(code)
    return src.parent


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('dest', type=Path)
    print(stage(parser.parse_args().dest.resolve()))
