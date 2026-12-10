# Changing something here

Read [docs/TRUST.md](docs/TRUST.md) and [docs/STATUS.md](docs/STATUS.md) first.

- **A weakness** is reported in private: see [SECURITY.md](SECURITY.md).
- **The sources in `engine/` are pinned.** Each is byte for byte what a gate wrote and tested, and
  `tools/verify_tree.py` fails when one differs. A change to the engine is a new gate: it writes the changed
  source, builds it, runs it on a ledger, and checks the run. A change without a gate is not taken.
- **Never commit a key.** No wallet file, no master secret, no recovery phrase, no address of a node with a key
  in it, no `.env`. `tools/scan_secrets.py` runs on every push; a new finding that is no secret is added to
  `tools/scan-allow.txt` with the reason, by a person who looked at it.
- **Words.** GHOST is confidential, not anonymous. Do not write that a trade cannot be seen, and do not call
  anything here audited before somebody independent has audited it. Say what was tested, where, and what was not.
