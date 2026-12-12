#!/usr/bin/env bash
# Exercise the exact Foundation-only importer compiled from the patched source.
set -euo pipefail
if [ "$#" -ne 1 ]; then
  echo "Usage: $0 /path/to/patched/Madeira" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 - "$1/app/Madeira/Library.swift" "$tmp/importer.swift" <<'PY'
from pathlib import Path
import sys
source = Path(sys.argv[1]).read_text()
start = 'enum PortDeckLibraryImportError: LocalizedError {'
end = 'struct PortDeckImportReview: Identifiable {'
if source.count(start) != 1 or source.count(end) != 1:
    raise SystemExit('Expected exactly one library importer')
contract = start + source.split(start, 1)[1].split(end, 1)[0]
Path(sys.argv[2]).write_text('import Foundation\n' + contract)
PY
cp "$root/MadeiraOverlay/tests/library_import_tests.swift" "$tmp/main.swift"
swiftc "$tmp/importer.swift" "$tmp/main.swift" -o "$tmp/import-tests"
"$tmp/import-tests"
