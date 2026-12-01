#!/bin/sh
#
# fetch-vendor.sh -- Download the three CDN-loaded JavaScript
# dependencies for the SPSE4 web client into spse4-web/vendor/.
#
# Run once after cloning, before serving on an airgapped machine
# or any environment without jsdelivr access.  Idempotent: skips
# files that already exist.
#
# Re-run after upgrading any pinned version.

set -e

VENDOR_DIR="$(cd "$(dirname "$0")" && pwd)/vendor"
mkdir -p "$VENDOR_DIR"
cd "$VENDOR_DIR"

# Pinned versions matching index.html.  Bump together if upgrading.

fetch() {
    local name="$1"
    local url="$2"
    if [ -s "$name" ]; then
        echo "  $name: already present ($(wc -c < "$name") bytes)"
        return
    fi
    echo "  $name: downloading from $url"
    curl -fsSL -o "$name" "$url"
    echo "    -> $(wc -c < "$name") bytes"
}

echo "Fetching SPSE4 web vendor dependencies into $VENDOR_DIR ..."
fetch cytoscape.min.js \
      'https://cdn.jsdelivr.net/npm/cytoscape@3.30.4/dist/cytoscape.min.js'
fetch dagre.min.js \
      'https://cdn.jsdelivr.net/npm/dagre@0.8.5/dist/dagre.min.js'
fetch cytoscape-dagre.js \
      'https://cdn.jsdelivr.net/npm/cytoscape-dagre@2.5.0/cytoscape-dagre.js'

echo "Done.  index.html references these as vendor/*.js (relative)."
