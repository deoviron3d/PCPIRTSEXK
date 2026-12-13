#!/usr/bin/env bash
# Exercise the pure state mapping; this is not a Madeira lifecycle or device test.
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
start = '// BEGIN PORTDECK LIBRARY SESSION STATE CONTRACT'
end = '// END PORTDECK LIBRARY SESSION STATE CONTRACT'
if source.count(start) != 1 or source.count(end) != 1:
    raise SystemExit('Expected exactly one library session state contract')
Path(sys.argv[2]).write_text('import Foundation\n' + source.split(start, 1)[1].split(end, 1)[0])
PY
cp "$root/MadeiraOverlay/tests/library_session_tests.swift" "$tmp/main.swift"
swiftc "$tmp/contract.swift" "$tmp/main.swift" -o "$tmp/library-session-tests"
"$tmp/library-session-tests"
