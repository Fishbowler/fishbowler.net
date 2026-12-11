#!/usr/bin/env bash
# Build the site into ./public and check it (internal links, images, scripts).
# Used as the Cloudflare Workers Builds build command, and works locally.
#
# Hugo is pinned in scripts/hugo.sh.
#
# External links aren't checked here, so a dead link elsewhere can't block a
# deploy. Run scripts/check-links.sh for those.
set -euo pipefail

HTML_PROOFER_VERSION='~> 5.2'

cd "$(dirname "$0")/.."
export GEM_HOME="$PWD/.cache/gems"

scripts/hugo.sh version
scripts/hugo.sh --environment production --cleanDestinationDir

if ! gem list -i html-proofer -v "$HTML_PROOFER_VERSION" >/dev/null 2>&1; then
  echo "Installing html-proofer $HTML_PROOFER_VERSION" >&2
  gem install --no-document html-proofer -v "$HTML_PROOFER_VERSION" >&2
fi

# --swap-urls treats absolute links to the live site as internal links.
# --no-enforce-https, --allow-missing-href and --ignore-missing-alt keep the
# behaviour of the html-proofer 3 setup this replaces (the theme has icons
# without alt text and anchors without href).
"$GEM_HOME/bin/htmlproofer" ./public \
  --disable-external \
  --no-enforce-https \
  --allow-missing-href \
  --ignore-missing-alt \
  --swap-urls '^https\://fishbowler.net/:/'
