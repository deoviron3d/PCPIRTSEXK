#!/usr/bin/env bash
# Apply the same reviewed overlay for validation and for the actual IPA build.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 /path/to/pinned/Madeira" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
checkout="$(cd "$1" && pwd)"
revision=fbad430410b4075192166172447c859714726de9
if [ "$(git -C "$checkout" rev-parse HEAD)" != "$revision" ]; then
  echo "Madeira checkout is not at required revision $revision" >&2
  exit 1
fi

shopt -s nullglob
patches=("$root"/MadeiraOverlay/patches/*.patch)
if [ "${#patches[@]}" -eq 0 ]; then
  echo "No Madeira overlay patches found" >&2
  exit 1
fi
for patch in "${patches[@]}"; do
  echo "Applying $(basename "$patch")"
  git -C "$checkout" apply --check "$patch"
  git -C "$checkout" apply "$patch"
done
git -C "$checkout" diff --check
