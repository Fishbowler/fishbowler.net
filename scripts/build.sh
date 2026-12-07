#!/usr/bin/env bash
# Build the site into ./public and check it (internal links, images, scripts).
# Used as the Cloudflare Workers Builds build command, and works locally.
#
# Hugo is pinned: the hyde-hyde theme uses template features removed in newer
# Hugo releases (.Site.GoogleAnalytics, .Site.DisqusShortname, `paginate`), so
# the site only builds on older versions. A matching Hugo on PATH is used if
# present; otherwise the pinned release is downloaded into .cache/.
#
# External links aren't checked here, so a dead link elsewhere can't block a
# deploy. Run scripts/check-links.sh for those.
set -euo pipefail

PINNED_HUGO=0.96.0
HTML_PROOFER_VERSION='~> 5.2'

cd "$(dirname "$0")/.."
cache="$PWD/.cache"
export GEM_HOME="$cache/gems"

hugo_bin() {
  if command -v hugo >/dev/null 2>&1 \
    && hugo version | grep -q "v${PINNED_HUGO}-.*+extended"; then
    command -v hugo
    return
  fi

  local dir="$cache/hugo/$PINNED_HUGO"
  if [[ ! -x "$dir/hugo" ]]; then
    local asset
    case "$(uname -s)-$(uname -m)" in
      Linux-x86_64)  asset="hugo_extended_${PINNED_HUGO}_Linux-64bit.tar.gz" ;;
      Darwin-arm64)  asset="hugo_extended_${PINNED_HUGO}_macOS-ARM64.tar.gz" ;;
      Darwin-x86_64) asset="hugo_extended_${PINNED_HUGO}_macOS-64bit.tar.gz" ;;
      *) echo "No Hugo $PINNED_HUGO download for $(uname -s)-$(uname -m)" >&2; exit 1 ;;
    esac
    local base="https://github.com/gohugoio/hugo/releases/download/v${PINNED_HUGO}"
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
  echo "$dir/hugo"
}

htmlproofer_bin() {
  if ! gem list -i html-proofer -v "$HTML_PROOFER_VERSION" >/dev/null 2>&1; then
    echo "Installing html-proofer $HTML_PROOFER_VERSION" >&2
    gem install --no-document html-proofer -v "$HTML_PROOFER_VERSION" >&2
  fi
  echo "$GEM_HOME/bin/htmlproofer"
}

hugo="$(hugo_bin)"
"$hugo" version
"$hugo" --environment production --cleanDestinationDir

# --swap-urls treats absolute links to the live site as internal links.
# --no-enforce-https, --allow-missing-href and --ignore-missing-alt keep the
# behaviour of the html-proofer 3 setup this replaces (the theme has icons
# without alt text and anchors without href).
"$(htmlproofer_bin)" ./public \
  --disable-external \
  --no-enforce-https \
  --allow-missing-href \
  --ignore-missing-alt \
  --swap-urls '^https\://fishbowler.net/:/'
