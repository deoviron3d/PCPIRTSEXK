#!/usr/bin/env bash
# Compile the real Foundation-only PortDeck export and Madeira importer together.
set -euo pipefail
if [ "$#" -ne 1 ]; then
  echo "Usage: $0 /path/to/patched/Madeira" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 - "$root/PortDeck/Sources/Core/MadeiraLibraryExport.swift" "$1/app/Madeira/Library.swift" "$tmp" <<'PY'
from pathlib import Path
import sys
portdeck, madeira = (Path(p).read_text() for p in sys.argv[1:3])
tmp = Path(sys.argv[3])
def extract(source, start, end):
    if source.count(start) != 1 or source.count(end) != 1:
        raise SystemExit('Expected exactly one contract: ' + start)
    return 'import Foundation\n' + start + source.split(start, 1)[1].split(end, 1)[0]
(tmp / 'export.swift').write_text(extract(portdeck, 'struct MadeiraLibraryExport: Codable, Equatable {', '/// FileExporter document'))
(tmp / 'import.swift').write_text(extract(madeira, 'enum PortDeckLibraryImportError: LocalizedError {', 'struct PortDeckImportReview: Identifiable {'))
PY
cp "$root/MadeiraOverlay/tests/roundtrip_contract_tests.swift" "$tmp/main.swift"
swiftc "$tmp/export.swift" "$tmp/import.swift" "$tmp/main.swift" -o "$tmp/roundtrip-tests"
"$tmp/roundtrip-tests"
