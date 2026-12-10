# Program files that are not in this repository

The launchpad repository holds four built program files of its earlier program for public native markets.
This repository holds no program file: they are left out. Their names, sizes and SHA-256 digests:

| File | Bytes | SHA-256 |
|---|---|---|
| `deployments/mainnet/v33-release/ghost_markets.so` | 547816 | `bb7545ae08ab37a83f6785f21a019103953c0d43a3e8a47d0162969193e5e411` |
| `deployments/review/v32-candidate/ghost_markets.so` | 545200 | `492686130734e565991d553ec88d6af7a4084061cb0fb03ca1a49520c831545a` |
| `deployments/review/v33-candidate/ghost_markets.so` | 547816 | `bb7545ae08ab37a83f6785f21a019103953c0d43a3e8a47d0162969193e5e411` |
| `deployments/review/v41-candidate/ghost_markets.so` | 550056 | `0bbb6ee73824e8077a0355021c6bf4178f9de0ffbeced0723a0316880e219efd` |

Everything else under `launchpad/` is the tree the gate V70 tested: the launchpad repository at its commit
`32e7db678e2948dbd26e3f1a4fe83afc0f8869ed` with the patch of that gate (94 files).

One document differs from that tree in three lines: in `docs/V35_NATIVE_LAUNCH_AND_ASSETS.md` three example paths
hold a placeholder, `/mnt/c/Users/YOUR_NAME/Downloads`, where the launchpad repository holds the path of one
machine. No test and no record reads those lines.
