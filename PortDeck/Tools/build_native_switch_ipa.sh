#!/usr/bin/env bash
# Build a per-title, no-JIT iOS IPA using the upstream nxnative toolchain.
# This script does not download or provide games, firmware, or encryption keys.
set -Eeuo pipefail

NXNATIVE_REPO="https://github.com/seedds/nxnative.git"
NXNATIVE_DIR="${NXNATIVE_DIR:-$HOME/Library/Application Support/PortDeck/nxnative}"

usage() {
  cat <<'USAGE'
PortDeck native Switch IPA builder (nxnative)

Usage:
  Tools/build_native_switch_ipa.sh <game-folder-or-.nup-or-dump-folder> [prod.keys] [output.ipa]

Inputs:
  Switch 1: folder containing your own .nsp/.xci/.nsz/.xcz files, plus prod.keys.
  Switch 2: supported .nup file or extracted dump folder; prod.keys are not needed.

Requirements (build host):
  Apple-silicon Mac, macOS 26.6+, Xcode 27.2+, Homebrew, arm64 Python 3.12+.
  Install upstream tools: brew install xcodegen zstd glslang
  Install Python tools: python3 -m pip install lz4 'capstone>=5,<6' fonttools nsz zbic 'backports.zstd; python_version < "3.14"'

The generated IPA is a standalone app for one game. It does not use JIT and is
not a universal emulator. See docs/NATIVE_SWITCH_NO_JIT.md for device limits.
USAGE
}

fail() { printf 'PortDeck native Switch build: %s\n' "$1" >&2; exit 1; }

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" || $# -eq 0 ]]; then
  usage
  exit 0
fi

if [[ $# -lt 1 || $# -gt 3 ]]; then usage >&2; exit 2; fi
INPUT="$1"
KEYS="${2:-}"
OUTPUT="${3:-}"

[[ -e "$INPUT" ]] || fail "Input does not exist: $INPUT"
[[ -f "$INPUT" || -d "$INPUT" ]] || fail "Input must be a file or directory."

absolute_existing_path() {
  local value="$1"
  if [[ -d "$value" ]]; then
    (cd "$value" && pwd -P)
  else
    local parent
    parent="$(cd "$(dirname "$value")" && pwd -P)" || return 1
    printf '%s/%s\n' "$parent" "$(basename "$value")"
  fi
}
INPUT="$(absolute_existing_path "$INPUT")"
if [[ -n "$KEYS" ]]; then
  [[ -f "$KEYS" ]] || fail "prod.keys file does not exist: $KEYS"
  KEYS="$(absolute_existing_path "$KEYS")"
fi
if [[ -n "$OUTPUT" ]]; then
  mkdir -p "$(dirname "$OUTPUT")"
  OUTPUT="$(absolute_existing_path "$OUTPUT")"
fi

# nxnative currently targets recent Apple silicon toolchains, not iOS device-side builds.
[[ "$(uname -s)" == "Darwin" ]] || fail "Run this builder on macOS, not on the iPhone or a Linux/Windows host."
[[ "$(uname -m)" == "arm64" ]] || fail "An Apple-silicon Mac (arm64) is required."

python3 - <<'PY' || fail "Python 3.12 or newer (arm64) is required."
import platform, sys
sys.exit(0 if sys.version_info >= (3, 12) and platform.machine() == "arm64" else 1)
PY

python3 - <<'PY' || fail "macOS 26.6 or newer is required by the current nxnative build instructions."
import subprocess, sys
v = subprocess.check_output(["sw_vers", "-productVersion"], text=True).strip()
parts = tuple(int(x) for x in v.split(".")[:2])
sys.exit(0 if parts >= (26, 6) else 1)
PY

command -v xcodebuild >/dev/null 2>&1 || fail "Xcode command-line tools are missing. Install Xcode 27.2 or newer and select it with xcode-select."
XCODE_VERSION="$(xcodebuild -version | awk '/^Xcode / {print $2; exit}')"
python3 - "$XCODE_VERSION" <<'PY' || fail "Xcode 27.2 or newer is required. Detected: ${XCODE_VERSION:-unknown}"
import sys
v = tuple(int(x) for x in sys.argv[1].split(".")[:2])
sys.exit(0 if v >= (27, 2) else 1)
PY

command -v brew >/dev/null 2>&1 || fail "Homebrew is required. Install it from https://brew.sh."
for package in xcodegen zstd glslang; do
  brew list --versions "$package" >/dev/null 2>&1 || fail "Missing Homebrew package '$package'. Install with: brew install xcodegen zstd glslang"
done
xcodebuild -showsdks | grep -qi 'iphoneos' || fail "The iOS SDK is missing. Install the iOS platform in Xcode > Settings > Components."
xcrun --find metal >/dev/null 2>&1 || fail "The Metal toolchain is missing. Run: xcodebuild -downloadComponent MetalToolchain"

NEEDS_KEYS=1
INPUT_EXTENSION="$(printf '%s' "${INPUT##*.}" | tr '[:upper:]' '[:lower:]')"
if [[ -f "$INPUT" && "$INPUT_EXTENSION" == "nup" ]]; then
  NEEDS_KEYS=0
elif [[ -d "$INPUT" ]] && find "$INPUT" -maxdepth 1 -type f -iname '*.nup' -print -quit | grep -q .; then
  NEEDS_KEYS=0
elif [[ -d "$INPUT" ]] && {
  [[ -f "$INPUT/base/exefs/main" ]] || [[ -f "$INPUT/exefs/main" ]] ||
  { [[ -d "$INPUT/updates" ]] && find "$INPUT/updates" -type f -path '*/exefs/main' -print -quit | grep -q .; }
}; then
  # nxnative accepts extracted Switch 2 dump folders without prod.keys.
  NEEDS_KEYS=0
fi

if [[ "$NEEDS_KEYS" -eq 1 ]]; then
  if [[ -z "$KEYS" || ! -f "$KEYS" ]]; then
    fail "Switch 1 NSP/XCI/NSZ/XCZ input requires the path to your own prod.keys as the second argument."
  fi
fi

if [[ ! -d "$NXNATIVE_DIR/.git" ]]; then
  mkdir -p "$(dirname "$NXNATIVE_DIR")"
  printf 'Cloning nxnative into: %s\n' "$NXNATIVE_DIR"
  git clone --depth 1 "$NXNATIVE_REPO" "$NXNATIVE_DIR"
else
  ORIGIN="$(git -C "$NXNATIVE_DIR" remote get-url origin 2>/dev/null || true)"
  [[ "$ORIGIN" == "$NXNATIVE_REPO" ]] || fail "Existing nxnative directory has an unexpected Git remote: $ORIGIN"
  printf 'Using existing nxnative checkout: %s\n' "$NXNATIVE_DIR"
  printf 'To update it, run: git -C "%s" pull --ff-only\n' "$NXNATIVE_DIR"
fi

[[ -f "$NXNATIVE_DIR/scripts/build_ipa_from_nsp.py" ]] || fail "The nxnative checkout is missing scripts/build_ipa_from_nsp.py. Update the checkout and retry."

# Confirm Python dependencies without changing the user's Python environment.
python3 - <<'PY' || fail "Missing Python dependencies. Install them with: python3 -m pip install lz4 'capstone>=5,<6' fonttools nsz zbic backports.zstd"
import importlib.util, sys
required = ("lz4", "capstone", "fontTools", "nsz", "zbic")
missing = [name for name in required if importlib.util.find_spec(name) is None]
if missing:
    print("Missing: " + ", ".join(missing), file=sys.stderr)
    sys.exit(1)
PY

cd "$NXNATIVE_DIR"
ARGS=("$INPUT")
if [[ "$NEEDS_KEYS" -eq 1 ]]; then ARGS+=(-k "$KEYS"); fi
if [[ -n "$OUTPUT" ]]; then ARGS+=(-o "$OUTPUT"); fi

printf '\nStarting nxnative build. First builds can take 30–60 minutes.\n'
printf 'Input: %s\n' "$INPUT"
python3 scripts/build_ipa_from_nsp.py "${ARGS[@]}"
printf '\nBuild command completed. Check the output path reported above, then sign/install the IPA with your normal sideloading workflow.\n'
