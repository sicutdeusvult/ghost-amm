#!/usr/bin/env bash
# Launch only in a dedicated network namespace shared with the settlement worker.
set -euo pipefail
umask 077
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
exec /usr/bin/python3 -ISB "$here/serve.py" "$@"
