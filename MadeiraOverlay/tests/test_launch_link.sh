#!/usr/bin/env bash
# Compile and test the exact Foundation-only parser from the patched Madeira source.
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
start = '// BEGIN PORTDECK LAUNCH LINK CONTRACT'
end = '// END PORTDECK LAUNCH LINK CONTRACT'
if source.count(start) != 1 or source.count(end) != 1:
    raise SystemExit('Expected exactly one launch-link contract')
contract = source.split(start, 1)[1].split(end, 1)[0]
Path(sys.argv[2]).write_text('import Foundation\n' + contract)
PY
cp "$root/MadeiraOverlay/tests/launch_link_tests.swift" "$tmp/main.swift"
swiftc "$tmp/contract.swift" "$tmp/main.swift" -o "$tmp/link-tests"
"$tmp/link-tests"
