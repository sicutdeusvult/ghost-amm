// Staged worker only. The archived proof driver stays byte-for-byte reproducible.
// The entire private scratch filesystem must still be discarded after process death.
mod private_inputs {
    use std::{
        fs::{self, File, OpenOptions},
        io::{self, Write},
        os::unix::fs::OpenOptionsExt,
        path::Path,
    };

    struct Witness<'a> {
        path: &'a Path,
        removed: bool,
    }

    impl Witness<'_> {
        fn remove(&mut self, allow_missing: bool) {
            match fs::remove_file(self.path) {
                Ok(()) => (),
                // The bridge may remove the input before returning an error.
                Err(e) if allow_missing && e.kind() == io::ErrorKind::NotFound => (),
                Err(_) => panic!("worker witness cleanup failed, discard scratch"),
            }
            self.removed = true;
        }
    }

    impl Drop for Witness<'_> {
        fn drop(&mut self) {
            if !self.removed {
                self.remove(true);
            }
        }
    }

    fn with_input(
        input: &Path,
        proof: &Path,
        export: &Path,
        write: impl FnOnce(&mut File) -> io::Result<()>,
        prove: impl FnOnce() -> Result<(), String>,
    ) -> Result<(), String> {
        // Never replace another request's work or delete an earlier proof.
        for path in [proof, export] {
            match fs::symlink_metadata(path) {
                Err(e) if e.kind() == io::ErrorKind::NotFound => (),
                _ => return Err("proof output path unavailable".into()),
            }
        }
        let mut file = OpenOptions::new()
            .create_new(true)
            .write(true)
            .mode(0o600)
            .open(input)
            .map_err(|_| "private proof input unavailable")?;
        let mut witness = Witness {
            path: input,
            removed: false,
        };
        let written = write(&mut file);
        drop(file);
        written.map_err(|_| "private proof input write failed")?;
        let result = prove();
        witness.remove(result.is_err());
        result
    }

    pub(super) fn prove(
        input: &Path,
        proof: &Path,
        export: &Path,
        data: &[u8],
        action: impl FnOnce() -> Result<(), String>,
    ) -> Result<(), String> {
        with_input(input, proof, export, |file| file.write_all(data), action)
    }

    #[cfg(test)]
    mod witness_tests {
        use super::*;
        use std::os::unix::fs::{DirBuilderExt, MetadataExt};

        fn exercise(label: &str, check: impl FnOnce(&Path, &Path, &Path)) {
            let dir =
                std::env::temp_dir().join(format!("ghost-input-{label}-{}", std::process::id()));
            fs::DirBuilder::new().mode(0o700).create(&dir).unwrap();
            check(
                &dir.join("case.json"),
                &dir.join("case.proof"),
                &dir.join("case.export"),
            );
            fs::remove_dir_all(dir).unwrap();
        }

        #[test]
        fn reject_preexisting_output_before_write() {
            exercise("output", |input, proof, export| {
                for path in [proof, export] {
                    fs::write(path, b"prior").unwrap();
                    assert!(
                        with_input(
                            input,
                            proof,
                            export,
                            |_| panic!("unexpected write"),
                            || panic!()
                        )
                        .is_err()
                    );
                    assert!(!input.exists());
                    assert_eq!(fs::read(path).unwrap(), b"prior");
                    fs::remove_file(path).unwrap();
                }
            });
        }

        #[test]
        fn exclusive_private_input() {
            exercise("exclusive", |input, proof, export| {
                prove(input, proof, export, b"synthetic", || {
                    assert_eq!(fs::metadata(input).unwrap().mode() & 0o7777, 0o600);
                    assert!(prove(input, proof, export, b"other", || panic!()).is_err());
                    assert_eq!(fs::read(input).unwrap(), b"synthetic");
                    Ok(())
                })
                .unwrap();
                assert!(!input.exists());
            });
        }

        #[test]
        fn partial_write_never_dispatches() {
            exercise("partial", |input, proof, export| {
                let err = with_input(
                    input,
                    proof,
                    export,
                    |file| {
                        file.write_all(b"partial")?;
                        Err(io::Error::other("simulated write error"))
                    },
                    || panic!("prover must not run"),
                );
                assert!(err.is_err());
                assert!(!input.exists());
            });
        }

        #[test]
        fn refused_proof_with_or_without_bridge_cleanup() {
            exercise("refusal", |input, proof, export| {
                for cleanup in [false, true] {
                    assert!(
                        prove(input, proof, export, b"synthetic", || {
                            if cleanup {
                                fs::remove_file(input).unwrap();
                            }
                            Err("refused".into())
                        })
                        .is_err()
                    );
                    assert!(!input.exists());
                }
            });
        }
    }
}

fn application_proof(
    xark: &Path,
    circuit: &Path,
    work: &Path,
    name: &str,
    witness_json: &str,
    crate_name: &str,
    fields: usize,
) -> Result<Vec<u8>, String> {
    use std::{
        ffi::OsStr,
        process::{Command, Stdio},
    };
    if name.is_empty()
        || name.len() > 96
        || !name
            .bytes()
            .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == b'-')
    {
        return Err("invalid proof name".into());
    }
    let input = work.join(format!("{name}.json"));
    let proofs = work.join(format!("{name}.proof"));
    let export = work.join(format!("{name}.export"));
    let run = |args: &[&OsStr]| -> Result<(), String> {
        let status = Command::new(xark)
            .env_clear()
            .env("PATH", "/usr/bin:/bin")
            .env("HOME", "/tmp")
            .args(args)
            .current_dir(circuit)
            .stdin(Stdio::null())
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status()
            .map_err(|_| "the circuit tool did not start")?;
        if status.success() {
            Ok(())
        } else {
            Err("the circuit tool refused the proof".into())
        }
    };
    private_inputs::prove(&input, &proofs, &export, witness_json.as_bytes(), || {
        run(&[
            "prove".as_ref(),
            "--inputs".as_ref(),
            input.as_os_str(),
            "--out".as_ref(),
            proofs.as_os_str(),
        ])
    })?;
    run(&[
        "export".as_ref(),
        "--proof".as_ref(),
        proofs.join("proof.bin").as_os_str(),
        "--public-inputs".as_ref(),
        proofs.join("public_inputs.bin").as_os_str(),
        "--out".as_ref(),
        export.as_os_str(),
        "--crate-name".as_ref(),
        crate_name.as_ref(),
    ])?;
    let wire = fs::read(export.join("instruction_data.bin")).map_err(|_| "missing proof export")?;
    if wire.len() != PROOF_BYTES + 32 * fields {
        return Err("unexpected proof length".into());
    }
    Ok(wire)
}
