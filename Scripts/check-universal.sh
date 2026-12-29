#!/bin/bash
set -euo pipefail
binary="${1:?pass the app executable}"
slices=$(lipo -archs "$binary")
for arch in arm64 x86_64; do
  [[ " $slices " == *" $arch "* ]] || { echo "Missing $arch" >&2; exit 1; }
  otool -arch "$arch" -l "$binary" | awk '$1=="minos"{print; ok=($2=="14.0")} END{exit !ok}'
done
