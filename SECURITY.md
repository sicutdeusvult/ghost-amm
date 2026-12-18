# Security

**Nothing here has been audited.** No independent review has read the relations, the program, the service or
the launchpad. A passed test gate is not a review. Do not send anything of value to a program of this
repository on the strength of what this repository says.

## To report a weakness

[Report a vulnerability privately](https://github.com/sicutdeusvult/ghost-amm/security/advisories/new).
Please keep security reports out of public issues. Include the affected commit or program address, impact
and a minimal reproduction with synthetic data. Omit keys, recovery phrases, wallet files and private RPC endpoints.

No bounty is promised, and no time by which an answer comes.

## What a reader should know first

[docs/TRUST.md](docs/TRUST.md) is the whole list. The four lines that matter most:

- **One wallet may replace the program on mainnet.** Whoever holds it can replace the program's rules, and with
  that take what its markets hold.
- **The keys of the two relations have one part, added by one person.** Whoever added it can forge proofs
  under them, if they kept their random numbers.
- **The platform reads everything.** The service that fills orders reads every order and every state of the
  markets it runs. It cannot pay anybody but the address an order names, and it can choose the sequence of fills.
- **Every test ran on a local validator.** Nothing has run on a real network but the deployment of the program
  and the registration of its ring.

## Keys in this repository

The repository includes public verification keys. The [mainnet build](deployments/mainnet/README.md)
contains the two public keys from the deployed program. Its [security record](deployments/mainnet/metadata/security.json)
links back to the source. A source match cannot establish that the setup was trustworthy or the program safe.

Keep signing keys, setup secrets and proving material outside the repository.
The repository runs `python3 tools/scan_secrets.py . --allow tools/scan-allow.txt` on every push.

What a reader will find, and what it is:

- **Test wallets made from fixed numbers.** The run of the engine (`engine/host/tests/signed_service.rs`) makes
  its wallets from seeds written in the test, thirty-two equal bytes each, and its service's master secret
  from the SHA-256 of a sentence. Anybody can derive them. They exist on local test ledgers only: never send
  anything to an address made from them.
- **Two verifying keys of a seeded setup**, in `engine/verifier`. They are for tests: anybody who knows the seed
  can forge proofs under them. The program in `engine/program` refuses to compile for anything but tests.
- **Made-up keys in the launchpad's tests**, such as `abcd1234-ef56-7890` for an API key. `tools/scan-allow.txt`
  lists each with the reason.

A node's address with a key in it, a wallet file, a master secret and a recovery phrase never belong in a
repository, an issue or a log. The service takes the address of its node from a file nobody but its owner can
read, and nothing it prints repeats it.
