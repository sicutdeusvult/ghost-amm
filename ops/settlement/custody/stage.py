"""Install the split payer in a disposable, staged settlement host only."""

from pathlib import Path

HERE = Path(__file__).resolve().parent


def replace_once(text: str, old: str, new: str) -> str:
    if text.count(old) != 1:
        raise ValueError(f"custody staging requires a unique source anchor {old[:45]!r}")
    return text.replace(old, new)


def stage(src: Path) -> None:
    src = src.resolve(strict=True)
    if src == HERE.parents[2] / "engine/host/src" or not (src / "delivery.rs").is_file():
        raise ValueError("custody requires an isolated staged worker")
    core = src / "core.rs"
    service = src / "service.rs"
    manifest = src.parent / "Cargo.toml"
    lock = src.parent / "Cargo.lock"
    copies = (src / "custody.rs", src / "bin/ghost-fee-signer.rs")
    if any(path.exists() or path.is_symlink() for path in copies):
        raise ValueError("custody already staged")
    if any(p.is_symlink() or p.stat().st_nlink != 1 for p in (core, service, manifest, lock)):
        raise ValueError("custody requires private staged files")

    # Retain exactly the pinned V1 message compiler. There is no signing fallback.
    code = replace_once(core.read_text(), "fn signed(seed:&[u8;32],ix:&Instruction,",
                        "fn fee_message(payer:Pubkey,ix:&Instruction,")
    code = replace_once(code, "let k=Keypair::new_from_array(*seed);let mut keys:", "let mut keys:")
    code = replace_once(code, "vec![(k.pubkey(),true,true)]", "vec![(payer,true,true)]")
    code = replace_once(code, '''    let signature=k.sign_message(&m);let mut t=m;t.extend_from_slice(signature.as_ref());
    assert!(t.len()<=4096,"a transaction of version 1 holds 4096 bytes; this one has {}",t.len());t''',
                        "    assert!(m.len()<=4096-64);m")
    code = replace_once(code, "struct Wallet{seed:[u8;32],keys:", "struct Wallet{keys:")
    code = replace_once(code, "Wallet{seed,keys,address,", "Wallet{keys,address,")
    code = replace_once(code, "its Solana address pays for what it delivers.",
                        "its Solana address identifies it separately from the fee payer.")

    svc = service.read_text()
    start = svc.index("    // The master secret is in a file")
    end = svc.index("    let (step,digits)", start)
    svc = replace_once(svc, svc[start:end], "    let master = custody::master(&a[1]);\n")
    for old, new in (
        ("    assert!(indexer_at.is_none()", "    custody::check_identity(&s.me);\n    assert!(indexer_at.is_none()"),
        ("fn hand_in(&mut self,signer:&[u8;32],ix:", "fn hand_in(&mut self,ix:"),
        ("        let flight=self.node.hand_in_guarded(&signed(signer,ix,&recent),market,last,height)?;",
         """        self.node.check_ledger();
        let packet = custody::request(ix, &recent, market, last)?;
        let flight=self.node.hand_in_guarded(&packet,market,last,height)?;"""),
        ("link.hand_in(&self.me.seed,ix,market,last)", "link.hand_in(ix,market,last)"),
        ("let me=self.me.solana;", "let me=custody::payer();"),
        ("link.account(&self.me.solana)", "link.account(&custody::payer())"),
        ("hex(s.me.solana.as_ref())", "hex(custody::payer().as_ref())"),
    ):
        svc = replace_once(svc, old, new)
    svc += '\ninclude!("custody.rs");\n'

    # Add direct imports from the already locked graph; no new packages.
    deps = {"ed25519-dalek": "2.2.0", "libc": "0.2.189", "zeroize": "1.9.0"}
    cargo = manifest.read_text()
    locked = lock.read_text()
    start = locked.index('name = "ghost-atomic-cpi-host"\n')
    end = locked.index("\n]", start)
    dep_start = locked.index('dependencies = [\n', start, end) + len('dependencies = [\n')
    names = locked[dep_start:end].splitlines()
    for name, version in deps.items():
        if locked.count(f'name = "{name}"\nversion = "{version}"\n') != 1:
            raise ValueError(f"missing locked {name}")
        cargo += f'{name} = "={version}"\n'
        names.append(f' "{name}",')
    locked = locked[:dep_start] + "\n".join(sorted(names)) + locked[end:]
    core.write_text(code)
    service.write_text(svc)
    manifest.write_text(cargo)
    lock.write_text(locked)
    for path in copies:
        path.write_bytes((HERE / path.name).read_bytes())
