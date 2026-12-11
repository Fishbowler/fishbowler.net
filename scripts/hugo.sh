#!/usr/bin/env bash
# Run the pinned version of Hugo (extended) with the given arguments.
#   e.g. scripts/hugo.sh server --buildDrafts --buildFuture
#
# A matching Hugo on PATH is used if present; otherwise the pinned release is
# downloaded into .cache/ and its checksum verified.
set -euo pipefail

PINNED_HUGO=0.96.0

cd "$(dirname "$0")/.."
dir="$PWD/.cache/hugo/$PINNED_HUGO"

if command -v hugo >/dev/null 2>&1 \
  && hugo version | grep -q "v${PINNED_HUGO}-.*+extended"; then
  exec hugo "$@"
fi

if [[ ! -x "$dir/hugo" ]]; then
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64)  asset="hugo_extended_${PINNED_HUGO}_Linux-64bit.tar.gz" ;;
    Darwin-arm64)  asset="hugo_extended_${PINNED_HUGO}_macOS-ARM64.tar.gz" ;;
    Darwin-x86_64) asset="hugo_extended_${PINNED_HUGO}_macOS-64bit.tar.gz" ;;
    *) echo "No Hugo $PINNED_HUGO download for $(uname -s)-$(uname -m)" >&2; exit 1 ;;
  esac
  base="https://github.com/gohugoio/hugo/releases/download/v${PINNED_HUGO}"
  echo "Downloading Hugo $PINNED_HUGO ($asset)" >&2
  mkdir -p "$dir"
  (
    cd "$dir"
    curl -fsSLO "$base/$asset"
    curl -fsSL "$base/hugo_${PINNED_HUGO}_checksums.txt" | grep " ${asset}\$" > checksum.txt
    if command -v sha256sum >/dev/null 2>&1; then sha256sum -c checksum.txt >&2
    else shasum -a 256 -c checksum.txt >&2; fi
    tar xzf "$asset" hugo
    rm "$asset" checksum.txt
  )
fi

exec "$dir/hugo" "$@"
