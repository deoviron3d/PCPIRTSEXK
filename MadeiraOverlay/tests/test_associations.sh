#!/usr/bin/env bash
# Type-check and exercise the exact association implementation with an in-memory writer.
set -euo pipefail
if [ "$#" -ne 1 ]; then
  echo "Usage: $0 /path/to/patched/Madeira" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 - "$1/app/Madeira/Library.swift" "$tmp/association.swift" <<'PY'
from pathlib import Path
import sys
source = Path(sys.argv[1]).read_text()
start = 'struct PortDeckImportedMetadata: Codable, Equatable {'
end = 'struct PortDeckImportReviewView: View {'
if source.count(start) != 1 or source.count(end) != 1:
    raise SystemExit('Expected exactly one batch association implementation')
contract = start + source.split(start, 1)[1].split(end, 1)[0]
Path(sys.argv[2]).write_text('import Foundation\n' + contract)
PY
swiftc -parse-as-library "$tmp/association.swift" "$root/MadeiraOverlay/tests/association_tests.swift" -o "$tmp/association-tests"
"$tmp/association-tests"
