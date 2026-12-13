#!/usr/bin/env bash
set -euo pipefail
if [ "$#" -ne 1 ]; then
  echo "Usage: $0 /path/to/patched/Madeira" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 - "$1/app/Madeira/Library.swift" "$root/PortDeck/Sources/Core/MadeiraLibraryExport.swift" "$tmp/contract.swift" <<'PY'
from pathlib import Path
import sys
source = Path(sys.argv[1]).read_text()
start = '// BEGIN MADEIRA DISCOVERY EXPORT CONTRACT'
end = '// END MADEIRA DISCOVERY EXPORT CONTRACT'
if source.count(start) != 1 or source.count(end) != 1:
    raise SystemExit('Expected exactly one discovery export contract')
portdeck = Path(sys.argv[2]).read_text()
import_start = 'struct MadeiraDiscoveryImport: Decodable, Identifiable {'
import_end = 'struct MadeiraDiscoveryReview: View {'
if portdeck.count(import_start) != 1 or portdeck.count(import_end) != 1:
    raise SystemExit('Expected exactly one PortDeck discovery import contract')
Path(sys.argv[3]).write_text('import Foundation\n' + source.split(start, 1)[1].split(end, 1)[0] +
                             import_start + portdeck.split(import_start, 1)[1].split(import_end, 1)[0])
PY
cp "$root/MadeiraOverlay/tests/discovery_export_tests.swift" "$tmp/main.swift"
swiftc "$tmp/contract.swift" "$tmp/main.swift" -o "$tmp/discovery-tests"
"$tmp/discovery-tests"
