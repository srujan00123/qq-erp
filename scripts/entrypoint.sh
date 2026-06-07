#!/bin/bash
set -e

# Refresh sites/assets/ on every container start.
#
# `sites/` is a persistent named volume, so anything inside it (including
# `sites/assets/`) is frozen at the volume's first-init time. New deploys
# bake fresh JS/CSS bundles with new hashes into the image, but the
# volume's stale `assets.json` keeps pointing at old bundles that no
# longer exist on disk → 404s + MIME-mismatch errors in the browser.
#
# Fix (mirrors upstream frappe_docker/resources/core/main-entrypoint.sh):
# the Dockerfile bakes assets to /home/frappe/frappe-bench/assets/ (outside
# the volume). At container start we symlink them into the volume so the
# served assets are always fresh.

ASSETS_PATH="/home/frappe/frappe-bench/sites/assets"
BAKED_PATH="/home/frappe/frappe-bench/assets"

echo "Linking fresh assets to volume..."
rm -rf "$ASSETS_PATH"
mkdir -p "$(dirname "$ASSETS_PATH")"
ln -s "$BAKED_PATH" "$ASSETS_PATH"

exec "$@"
