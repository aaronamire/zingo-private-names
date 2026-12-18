#!/usr/bin/env bash
# Builds dist/<tag>-verification.zip: the evidence, the exact commits of the
# submission repo and both forks, and SHA-256 sums of every file in it, so a
# judge can check the bundle against this repo. Usage: scripts/verification-bundle.sh <tag>
set -euo pipefail
tag="${1:?usage: $0 <tag>}"
root="$(cd "$(dirname "$0")/.." && pwd)"
out="$root/dist/$tag-verification"
rm -rf "$out" "$out.zip"
mkdir -p "$out"
cp -r "$root/evidence" "$out/evidence"
cp "$root/README.md" "$root/HOW-IT-WORKS.md" "$out/"
{
  echo "tag: $tag"
  echo "made: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "submission repo: $(git -C "$root" rev-parse HEAD)"
  echo "zingo-pc (aaronamire/zingo-pc, feat/zns-over-mixnet): $(git -C "$root/zingo-pc" rev-parse HEAD)"
  echo "zingolib (aaronamire/zingolib, feat/zns-over-mixnet): $(git -C "$root/zingolib" rev-parse HEAD)"
  echo "zingo-pc base (zingolabs/zingo-pc dev): a300dab3a52ee87afe4d6a21e5f23e1fd6df0c56"
  echo "zingolib base (as pinned by Zingo PC): 1b088d2c63fb798e92799186a2061bcae17260d1"
  echo "zingolib pinned by zingo-pc: $(grep -o 'rev = "[0-9a-f]*"' "$root/zingo-pc/native/Cargo.toml" | sort -u | tr '\n' ' ')"
} > "$out/COMMITS.txt"
(cd "$out" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS)
(cd "$root/dist" && zip -qr "$tag-verification.zip" "$tag-verification")
rm -rf "$out"
echo "$root/dist/$tag-verification.zip"
