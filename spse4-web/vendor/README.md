# vendor/

Locally-hosted copies of the three JavaScript dependencies that
`index.html` loads:

| File                  | Source                                  | Version |
|-----------------------|-----------------------------------------|---------|
| `cytoscape.min.js`    | npm cytoscape (graph rendering)         | 3.30.4  |
| `dagre.min.js`        | npm dagre (DAG layout algorithm)        | 0.8.5   |
| `cytoscape-dagre.js`  | npm cytoscape-dagre (cytoscape adapter) | 2.5.0   |

This directory is intentionally not checked into git (see
`.gitignore`).  Run `../fetch-vendor.sh` once after cloning to
populate it.

## Why vendor rather than CDN?

- **Airgapped operation.**  SPSE4 needs to work on machines without
  internet access (development on isolated workstations, deployment
  in network-restricted environments).
- **Privacy.**  CDN requests leak `Referer` and IP information to a
  third party (jsdelivr.net) every time the app loads.
- **Reproducibility.**  CDN-hosted versions can in principle change
  or disappear; vendored copies pin the exact bytes.
- **Offline development.**  Editing the UI doesn't require an
  internet connection.

## Upgrading

To upgrade a pinned version:

1. Update the URL in both `../index.html` and `../fetch-vendor.sh`.
2. Delete the corresponding file in this directory.
3. Re-run `../fetch-vendor.sh`.
4. Test in a browser.  Cytoscape upgrades sometimes have breaking
   changes; the `cytoscape-dagre` adapter version must match the
   Cytoscape major version.
