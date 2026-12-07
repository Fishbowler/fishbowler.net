#!/usr/bin/env bash
# Check external links in posts and templates with lychee.
# Settings and the ignore list live in lychee.toml.
#
# Usage: scripts/check-links.sh [extra lychee args...]
#   e.g. scripts/check-links.sh --verbose
#
# Install lychee first: brew install lychee
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v lychee >/dev/null 2>&1; then
  echo "lychee not found. Install it with: brew install lychee" >&2
  exit 127
fi

exec lychee \
  --config lychee.toml \
  --cache --max-cache-age 1d \
  --format detailed \
  "$@" \
  './content/**/*.md' \
  './layouts/**/*.html'
