#!/usr/bin/env bash
# Check the actual ARM64 exports used by .NET Android's generated Java wrappers.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
unzip -p "$1" lib/arm64-v8a/libxamarin-app.so > "$tmp/runtime.so"
readelf --dyn-syms --wide "$tmp/runtime.so" | awk '$4=="FUNC" && $5=="GLOBAL" && $7!="UND" {print $8}' > "$tmp/exports"
for callback in MainActivity_n_1onCreate MainActivity_n_1onDestroy \
  AndroidGameActivity_n_1onCreate AndroidGameActivity_n_1onResume \
  AndroidGameActivity_n_1onPause AndroidGameActivity_n_1onDestroy; do
    if ! grep -Eq "^Java_[[:alnum:]]+_${callback}(__.*)?$" "$tmp/exports"; then
        echo "Missing Android startup callback: $callback. Rebuild from clean bin and obj directories." >&2
        exit 1
    fi
done
echo "Android activity callbacks verified."
