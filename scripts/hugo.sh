#!/usr/bin/env bash
# Run the pinned version of Hugo with the given arguments.
#   e.g. scripts/hugo.sh server --buildDrafts --buildFuture
#
# A matching Hugo on PATH is used if present; otherwise the pinned release is
# downloaded into .cache/ and its checksum verified.
set -euo pipefail

PINNED_HUGO=0.172.0

cd "$(dirname "$0")/.."
dir="$PWD/.cache/hugo/$PINNED_HUGO"

if command -v hugo >/dev/null 2>&1 \
  && grep -q "^hugo v${PINNED_HUGO}-" <<<"$(hugo version)"; then
  exec hugo "$@"
fi

if [[ ! -x "$dir/hugo" ]]; then
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64)  asset="hugo_${PINNED_HUGO}_linux-amd64.tar.gz" ;;
    Linux-aarch64) asset="hugo_${PINNED_HUGO}_linux-arm64.tar.gz" ;;
    # macOS releases only come as an installer package; it's unpacked, not installed.
    Darwin-*)      asset="hugo_${PINNED_HUGO}_darwin-universal.pkg" ;;
    *) echo "No Hugo $PINNED_HUGO download for $(uname -s)-$(uname -m)" >&2; exit 1 ;;
  esac
  base="https://github.com/gohugoio/hugo/releases/download/v${PINNED_HUGO}"
  echo "Downloading Hugo $PINNED_HUGO ($asset)" >&2
  rm -rf "$dir"
  mkdir -p "$dir"
  (
    cd "$dir"
    curl -fsSLO "$base/$asset"
    curl -fsSL "$base/hugo_${PINNED_HUGO}_checksums.txt" | grep " ${asset}\$" > checksum.txt
    if command -v sha256sum >/dev/null 2>&1; then sha256sum -c checksum.txt >&2
    else shasum -a 256 -c checksum.txt >&2; fi
    case "$asset" in
      *.tar.gz) tar xzf "$asset" hugo ;;
      *.pkg)
        pkgutil --expand-full "$asset" pkg
        mv pkg/Payload/hugo hugo
        rm -rf pkg ;;
    esac
    rm "$asset" checksum.txt
  )
fi

exec "$dir/hugo" "$@"
