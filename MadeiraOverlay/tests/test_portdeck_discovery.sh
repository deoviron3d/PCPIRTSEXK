#!/usr/bin/env bash
# Type-check and exercise the actual Foundation-only PortDeck discovery planner.
set -euo pipefail
if [ "$#" -ne 0 ]; then
  echo "Usage: $0" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 - "$root/PortDeck/Sources/Core/MadeiraLibraryExport.swift" "$tmp/contract.swift" <<'PY'
from pathlib import Path
import sys
source = Path(sys.argv[1]).read_text()
start = 'struct MadeiraDiscoveryImport: Decodable, Identifiable {'
end = 'struct MadeiraDiscoveryReview: View {'
if source.count(start) != 1 or source.count(end) != 1:
    raise SystemExit('Expected exactly one PortDeck discovery contract')
Path(sys.argv[2]).write_text('import Foundation\n' + start + source.split(start, 1)[1].split(end, 1)[0])
PY
cp "$root/MadeiraOverlay/tests/portdeck_discovery_tests.swift" "$tmp/main.swift"
swiftc "$tmp/contract.swift" "$tmp/main.swift" -o "$tmp/discovery-import-tests"
"$tmp/discovery-import-tests"
