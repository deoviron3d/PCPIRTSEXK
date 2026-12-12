#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

plutil -lint PortDeck.xcodeproj/project.pbxproj
plutil -lint Config/PortDeck.entitlements
plutil -lint Config/Info.plist
bash -n Tools/build_native_switch_ipa.sh
bash Tools/build_native_switch_ipa.sh --help >/dev/null

while IFS= read -r file; do
  swiftc -frontend -parse "$file"
done < <(find Sources Tests -name '*.swift' -type f | sort)

python3 -c 'import xml.etree.ElementTree as ET; ET.parse("PortDeck.xcodeproj/xcshareddata/xcschemes/PortDeck.xcscheme")'
grep -q 'PlatformServices.swift' PortDeck.xcodeproj/project.pbxproj
grep -q 'ManagementView.swift' PortDeck.xcodeproj/project.pbxproj
grep -q 'PortDeckTests' PortDeck.xcodeproj/project.pbxproj
grep -q 'guard let descriptor = RuntimeRegistry.descriptor' Sources/UI/PlayerModel.swift
grep -q 'DiagnosticRedactor' Sources/Core/PlatformServices.swift
grep -q 'validatedBackupURL' Sources/Core/PlatformServices.swift
grep -q 'unloadIfContextWasNotCreated' Sources/Runtimes/NativeFrameworkRuntime.swift
grep -q 'pd_abi_version' Sources/Runtimes/NativeFrameworkRuntime.swift
grep -q 'RuntimeRegistry.preflight' Sources/UI/PlayerModel.swift
grep -q 'isValidFrameworkName' Sources/Runtimes/NativeFrameworkRuntime.swift
grep -q 'AdaptiveResolution' Sources/Core/PerfMonitor.swift
grep -q 'CADisableMinimumFrameDurationOnPhone' Config/Info.plist

# The hand-maintained Xcode project must compile every Swift source and test file.
while IFS= read -r file; do
  name="$(basename "$file")"
  if ! grep -Eq "path = \"?$name\"?;" PortDeck.xcodeproj/project.pbxproj; then
    echo "Swift file is not referenced by the Xcode project: $file" >&2
    exit 1
  fi
done < <(find Sources Tests -name '*.swift' -type f | sort)
if grep -R '?? DemoRuntime()' Sources; then
  echo 'Unsafe unknown-runtime fallback detected.' >&2
  exit 1
fi

echo 'PortDeck static validation passed. This does not replace an Xcode build or on-device tests.'
