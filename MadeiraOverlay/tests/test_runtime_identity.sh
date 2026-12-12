#!/usr/bin/env bash
set -euo pipefail
if [ "$#" -ne 1 ]; then
  echo "Usage: $0 /path/to/patched/Madeira" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 - "$1/app/Madeira/Library.swift" "$tmp/contract.swift" <<'PY'
from pathlib import Path
import sys
source = Path(sys.argv[1]).read_text()
start = 'enum PortDeckMadeiraRuntimeStatus: String {'
end = 'enum PortDeckMadeiraLaunchRequestResult: Equatable {'
if source.count(start) != 1 or source.count(end) != 1:
    raise SystemExit('Expected exactly one Madeira runtime identity contract')
Path(sys.argv[2]).write_text('import Foundation\n' + start + source.split(start, 1)[1].split(end, 1)[0])
PY
swiftc -parse-as-library "$tmp/contract.swift" "$root/MadeiraOverlay/tests/runtime_identity_tests.swift" -o "$tmp/runtime-identity-tests"
"$tmp/runtime-identity-tests"
