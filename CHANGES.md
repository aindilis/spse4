# SPSE4 — Changelog

## v0.3.11 — 2026-12-16

### Added

- **Marks across microtheories** in the web client, after SPSE2's
  "Select > By Search".  Marked tasks get an orange border, the
  microtheory selector shows how many each holds, and the status line
  counts them.  `/` marks every task whose id or text matches (a
  case-insensitive regex; plain text works too), `M` marks pasted ids
  (efs-brief's `ready:` line works as is; empty input clears), and `m`
  goes to the next marked task, switching microtheory as needed.  `Esc`
  clears the selection first, then (pressed again) the marks.  Searches
  read all microtheories in parallel, with a "searching" cue.
  `?mark=a,b,mt/c` marks tasks on load.  Client only: no server change.

## v0.3.10 — 2026-12-16

### Added

- **`spse4-show`**: print microtheories from the command line, from
  MySQL (`--mysql=DSN`) or a seed file (`--load=FILE`), with no running
  server.  Formats: `prolog` (default; `task/3` and `edge/5` terms shaped
  like `task_create/3` and `edge_assert/5`, readable back), `facts`
  (`ist/2`), `json`, `text`.  `--status`, `--ready`, `--goal`.  Never
  writes to the store.  Man page `spse4-show(1)`.

## v0.3.9 — 2026-12-16

### Fixed

- **Shortcut keys after picking a microtheory.** The dropdown kept
  keyboard focus, so a key such as `l` went to its type-ahead and switched
  to the first microtheory starting with that letter (an empty parent
  such as `lab_infra`), which looked as if the tasks had vanished. The
  dropdown now gives up focus after a pick. No data was ever changed.
- **Empty view message** names the microtheory and explains that a parent
  microtheory's tasks are in its specializations.

## v0.3.8 — 2026-12-15

### Added

- **`man spse4-server`**: options, browser keys, files, examples.
- **`docs/USING.md`**: microtheories, tasks, edges and gates, durations
  and PERT, goals and the critical path (with its limits), the browser
  client, seed files, storage and accounts.

## v0.3.7 — 2026-12-15

### Added

- **"full text" toggle** in the web client (toolbar chip, or the `l`
  key): task boxes show the task's text, wrapped at 200px, instead of
  its id.  Remembered per browser.

## v0.3.6 — 2026-12-15

### Changed

- **The scheduler counts only remaining work.**  Tasks whose status is
  completed, cancelled, skipped, obsoleted, rejected or deleted count
  zero time for earliest start, latest finish and slack, and are left
  out of the critical path.  Two new scheduler tests cover it.

## v0.3.5 — 2026-12-15

### Changed

- **PERT durations count in scheduling.**  A task with
  `duration = distribution(pert, [O, M, P])` (seconds) now uses the
  PERT mean `(O + 4M + P) / 6` for earliest start, latest finish,
  slack and the critical path; before, it counted as zero.  Two new
  scheduler tests cover it.

## v0.3.4 — 2026-12-14

MySQL storage from the command line, and install instructions.

### Added

- **`spse4-server --mysql=DSN`** keeps microtheories and tasks in
  MySQL/MariaDB through prolog-mysql-store.  The backend is switched
  before `--load` runs, so seed files and the `me` account see the
  stored data.  The banner reports the storage in use.
- **`pack-spse4-server/examples/smoke_seed.pl`**: a three-task seed,
  safe to load more than once, for checking an install and that data
  survives a restart with `--mysql`.
- **`INSTALL.txt`**: step-by-step install with checks, in memory and
  with MySQL.

## v0.3.3 — 2026-12-14

Packaged MySQL store.

### Changed

- **The Debian package depends on `prolog-mysql-store` (>= 1.0.1)**,
  now packaged on its own.  `spse4-server` and `run_all_tests.pl` add
  `/usr/share/prolog-mysql-store/prolog` to the library path when it
  exists, so the MySQL backend's `library(mysql_store)` loads from the
  package.  The in-memory backend is still the default; the MySQL
  backend needs a database and ODBC set up as in prolog-mysql-store's
  README.Debian.

## v0.3.2 — 2026-12-01

Packaging and a launcher.

### Added

- **Debian packaging** (`debian/`), built with dpkg-dev alone (no
  debhelper): the six packs, the web client, examples and docs install
  under `/usr/share/spse4`.  Run `spse4-web/fetch-vendor.sh` before
  building; the build stops if the client's JavaScript libraries are
  missing, so a package never ships a client that cannot load.
- **`spse4-server` command** (`bin/spse4-server`,
  `tools/spse4_server_cli.pl`): `--port`, `--bind` (localhost by
  default), `--load=FILE` (calls `spse4_seed/0` if FILE defines it),
  `--users=FILE`, `--packs=installed` (prefer `pack_install`ed packs,
  falling back to the bundled ones; nothing is downloaded), and
  `--open` (the login link in a private browser window).  Without a
  users file it makes one account with a fresh random password, and
  warns when no microtheories exist.

## v0.3.1 — 2026-12-01

Security fix: the server's default bind.

### Security

- **`spse4_server` listened on every network interface by default**,
  although it reported `listening at http://localhost:4040/`.  The
  start code passed a bare `port(Port)` to `http_server/2`, which binds
  all interfaces; only `port(Host:Port)` restricts it.  If you ran the
  server (including `examples/server_demo.pl` and its demo accounts)
  on a shared network, update.  Fixed: the default `bind(localhost)`
  now listens on 127.0.0.1 only; `bind('0.0.0.0')` still listens on
  every interface, and any other host or IP binds that interface.
  The mapping is `listen_address_/3` in `spse4_server.pl`.

### Added

- Tests `listen_address_mapping` and
  `default_listens_on_loopback_only` (the latter reads
  `/proc/net/tcp` on Linux and checks the listening socket is
  127.0.0.1).

### Changed

- `spse4-web`: the microtheory selector follows `?mt=` (it showed a
  blank when the microtheory wasn't one of its built-in options), and
  `?mts=a,b` lists exactly those microtheories.
- `spse4-web/fetch-vendor.sh` downloads the JavaScript dependencies
  for offline use; `spse4-web/vendor/*.js` is git-ignored.

## v0.3.0 — 2026-05-10

Persistent storage backend.  The microtheory store gets a pluggable
backend interface and a `prolog-mysql-store`-backed implementation
alongside the original in-memory backend.  Server starts default to
the in-memory backend (no setup change for existing users); pass
`mt_store_backend(mysql([connection_id(_)]))` to persist.

### Added

- **`pack-mt-store` v0.2.0**: sixteen-callback BACKEND CALLBACK
  INTERFACE documented in `prolog/mt_store.pl`.  Backends register
  via `mt_store:backend_register/1`; `mt_store`'s public API is
  unchanged, so `pack-spse4-core`, `pack-spse4-server`, and tests
  need no source changes when the backend is swapped at runtime.
  The reference (memory) backend stays in-module so
  `library(mt_store)` still works zero-config.

- **`pack-mt-store/prolog/mt_store_mysql.pl`**: MySQL backend.  User
  facts (the four shapes asserted by `spse4_core`) ride through
  `prolog-mysql-store`'s `formulae` table with its argument-indexing
  and per-functor cache.  Microtheory-level metadata (registry,
  properties, specialization edges, ACL grants, audit log) lives in
  five small InnoDB/utf8mb4 addon tables defined by
  `sql/spse4_addon.sql`.  All sixteen callbacks are wrapped in a
  module-private `with_mutex(spse4_mt_mysql, _)` because
  `prolog-mysql-store` gives us a single ODBC handle per
  ConnectionId; SWI's HTTP server worker threads thus serialize on
  this lock.  Read-side callbacks use a snapshot-and-yield pattern
  (collect under the lock, member outside) so backtracking through
  results never holds the lock across user code.  Init-time priming
  reads `mt_registry` rows and walks them through
  `store_ensure_context/2` to seed `prolog-mysql-store`'s context
  cache for cross-session continuity.

- **`pack-mt-store/sql/spse4_schema.sql`**: a verbatim copy of
  `prolog-mysql-store`'s `docs/schema.sql`, shipped here so v0.3.0
  setup is self-contained.

- **`pack-mt-store/sql/spse4_addon.sql`**: five InnoDB tables
  (`mt_registry`, `mt_property`, `mt_specialization`, `mt_acl`,
  `mt_audit`) for microtheory-level state.  Foreign keys cascade
  from registry except on `mt_audit`, which is intentionally
  detached so dropping a microtheory does not silently erase its
  audit trail.  `mt_audit.recorded_at_epoch DOUBLE` preserves the
  sub-second precision of `get_time/1`; a TIMESTAMP column is
  alongside for human and BI-tool queries.

- **`pack-spse4-server` v0.3.0**: `spse4_server_start/1` accepts a
  new `mt_store_backend(Spec)` option.  `Spec = memory` (default,
  zero-config) keeps the prior behavior.  `Spec = mysql(MySqlOpts)`
  loads `mt_store_mysql` on demand and switches the dispatcher to
  it.  Future backends plug in as additional clauses of the
  one-line `setup_mt_store_backend_/1` helper without touching any
  other code.

- **`pack-mt-store/t/mt_store_mysql.plt`**: thirteen tests covering
  create/list, assert/ist, retract idempotence, specialization +
  inheritance, cycle refusal, properties, audit log, ACL grant /
  revoke / check, public visibility, and persistence-across-cache-
  drop (the canonical "would survive a server restart" check).
  Each test is gated on a `mysql_available_/0` condition that
  probes module loadability, the `SPSE4_MYSQL_DSN` env var, and a
  live connection.  When any check fails the tests skip cleanly,
  so `run_all_tests.pl` continues to pass on a fresh clone with
  no MySQL setup.

- **`pack-mt-store/t/mt_store.plt`**: now uses the new
  `mt_store:reset_memory_backend/0` helper for setup, instead of
  reaching into the backend's dynamic predicates.  Same coverage,
  cleaner abstraction.

### Changed

- **`pack-mt-store/README.md`**: documents the BACKEND CALLBACK
  INTERFACE, both shipping backends, the MySQL setup recipe (apply
  both schema files, `~/.odbc.ini` example, env vars for tests),
  and the test-skip semantics.

### Notes

- This sandbox could not install SWI-Prolog (the dpkg mirror was
  unreachable), so the v0.3.0 source has been reviewed statically
  but not run.  Run `swipl -s run_all_tests.pl` locally before
  trusting the release; the memory backend should pass all 128 of
  the v0.2.3 tests (they should not have regressed because the
  public API of `mt_store` is unchanged), and the MySQL tests
  should skip if no DSN is configured.

- A third backend — a hand-rolled SQL-direct rewrite of
  `prolog-mysql-store` with a connection pool, prepared statements,
  proper read-through caching with invalidation, and transparent
  persistence — is on the v0.4.x roadmap.  The sixteen-callback
  interface in `mt_store.pl` is the contract that future backend
  will implement; nothing else need change.

- The MySQL backend's read-side callbacks currently fetch entire
  result sets and filter in Prolog (e.g. `mt_audit_since/3` reads
  the whole audit log every call).  Acceptable for v0.3.0's
  expected workload, gratuitous at scale.  The future SQL-direct
  backend will push these predicates' selectivity into SQL.

- The MySQL backend cannot store bare-atom facts (e.g. `mt_assert(mt,
  foo)`) because `prolog-mysql-store`'s term decomposition assumes
  every fact is compound — it calls `arg/3` on the input. This isn't a
  real limit for SPSE4, where all asserted facts are at least
  `task(_)`, `task_property(_,_,_)`, `edge(_,_,_)`, or
  `edge_property(_,_,_,_,_)`, but it's worth knowing. The planned
  SQL-direct successor backend will handle bare atoms natively.

## v0.2.3 — 2026-05-10

Local-development security hardening.  Two changes that make the demo
safer to leave running while you debug, with no setup required for
the out-of-the-box experience.

### Changed

- **`pack-spse4-server`**: `spse4_server_start/1` now honors its
  `bind/1` option (previously documented but ignored).  Default is
  `localhost`, matching the existing docstring.  Pass
  `bind('0.0.0.0')` to listen on every interface.  Plain HTTP basic
  auth is not safe to expose past localhost without TLS in front,
  hence the localhost default.

- **`pack-spse4-server/examples/server_demo.pl`**: looks up user
  accounts in three places, taking the first that exists:
  1. The file named by `$SPSE4_USERS`, if set.
  2. `~/.config/spse4/users.pl`, if it exists.
  3. Built-in throwaway fallback (seeds `demo`/`demo` and
     `bob`/`pass` in memory).

  Lookup files are consulted with `consult/1`, so directives like
  `:- spse4_user_add(name, "plaintext", ACL).` work directly — the
  password is hashed at load time and the plaintext never enters
  the in-memory user record.  The location is outside the working
  tree, so `git status` will never offer to stage your private
  credentials.  A malformed file is reported on stderr and the loader
  falls through to the next source rather than refusing to start.

- **`server_demo.pl`** also now reads `$SPSE4_BIND`, defaulting to
  `localhost`.  Set `SPSE4_BIND=0.0.0.0` (or any specific address)
  to expose the server on the LAN or Tailnet.  The startup banner
  reports the bind interface when it isn't localhost.

- Demo credentials renamed from `alice`/`hunter2` to `demo`/`demo`
  in all source, docs, comments, and tests.  More self-documenting
  as obviously-throwaway demo values.

### Notes

- The `users_file` mechanism in `spse4_server_start/1` is unchanged
  (still the production path: `user(Name, HashedPassword, ACL).`
  facts).  The new lookup is purely a `server_demo.pl` convenience.
- Test count unchanged: the existing `user_add_and_acl` test
  continues to verify the same predicate behavior under the renamed
  fixture user.

## v0.2.2 — 2026-05-10

Edge editing closes the structural-CRUD story.  Tasks gained add/delete
in v0.2.0 and inline status edit in v0.2.1; v0.2.2 brings the same
treatment to edges.  You can now create new edges through a toolbar
modal, edit any edge's property dict in place, or delete an edge from
the side-panel row — all with the same auth, ACL, and broadcast
semantics as task mutations.

### Added

- **`pack-spse4-server`**: REST mutation endpoints for edges
  - `POST /edges`  body `{mt, from, kind, to[, props]}`            — 201 / 400 / 401 / 403 / 404 / 409
  - `DELETE /edges/<mt>/<from>/<kind>/<to>`                        — 200 / 401 / 403 / 404
  - `PATCH /edges/<mt>/<from>/<kind>/<to>` body `{props: {...}}`   — 200 / 400 / 401 / 403 / 404

  All three require authentication (401 if anon) and enforce the
  per-microtheory write ACL (403 if denied).  POST returns 409 if the
  edge already exists, 404 if either endpoint task is missing, and 400
  if the edge kind is not in `valid_edge_kind/1`.  PATCH replaces the
  edge's property dict wholesale (it is not a merge — pass the full
  desired props).  Mutations broadcast `edge_added` /
  `edge_removed` / `edge_property_changed` per the v0.2.0 event
  vocabulary, and propagate to other clients through the existing
  `/events` poll relay.

- **`spse4-web`**:
  - "+ Edge" button in the toolbar opens a modal for adding a new edge
    (from, to, kind, props).  Keyboard shortcut: `e`.  When the modal
    opens with a task selected, From is pre-filled with the current
    selection and focus jumps to To.
  - Each row in the side panel's "depends on" / "depended on by"
    sections now has a per-row `✎ edit-props` and `✕ delete` action.
    Edit opens the same modal in edit-mode (from/kind/to disabled,
    props editable).  Delete confirms then calls `DELETE /edges/...`.
    The clickable body of the row (kind badge + endpoint id + status)
    remains the navigation target; action-button clicks
    `stopPropagation()` so they don't navigate.
  - `API.createEdge`, `API.deleteEdge`, and `API.updateEdgeProps`
    clients matching the new REST endpoints, with auth-aware fetch
    and structured error handling.
  - Edge-kind badges in the side panel are color-coded to match the
    cytoscape edge colors (provides=blue, attacks=red, supports=green,
    eases=neutral-dotted; depends and the rare kinds use the default
    neutral chip).

- **Tests**: 12 new PlUnit tests in `pack-spse4-server` covering
  POST/DELETE/PATCH happy paths and error conditions (anon-denied,
  ACL-denied wrong mt, 404 on missing endpoint task, 404 on missing
  edge, 409 on duplicate, 400 on unknown kind), plus broadcast-fires
  verification for both `edge_added` (POST) and `edge_property_changed`
  (PATCH).

### Changed

- `pack-spse4-server` version bumped to 0.2.2; `/health` now reports
  `version: "0.2.2"`.  The startup banner lists the three new `/edges`
  routes.

### Notes

- v0.2.2 closes the basic CRUD story: tasks and edges both have
  add / inline-edit / delete UI, all backed by REST endpoints with
  consistent auth, ACL, and broadcast semantics.  WebSocket push
  (replacing the 3-second poll), `spse4-mode.el`, and the
  multi-instance broadcast demo recording remain on the v0.2.x
  roadmap.

## v0.2.1 — 2026-05-10

Status-edit completes the basic CRUD story.  Click the status pill in
the side panel; pick a new value from the dropdown; the change
propagates to other open tabs through the existing broadcast → poll
relay.

### Added

- **`pack-spse4-server`**: `PATCH /tasks/<mt>/<id>` endpoint accepting
  `{status: "<new_status>"}` JSON body.  Returns 200/400/401/403/404,
  with the same auth and ACL semantics as POST/DELETE.  Invalid
  statuses (anything outside `validate_property_/2`'s `oneof` list)
  return 400.

- **`spse4-web`**: the side-panel status pill is now clickable.
  Click swaps the pill for an inline `<select>` populated with all 11
  legal statuses.  Change/Enter commits via `PATCH`; Escape cancels.
  Optimistic UI: the new status renders immediately, with a rollback
  on server error.  The 3-second poll is suppressed while a status
  edit is in progress, so background refreshes don't clobber the
  open dropdown.

- **Tests**: 7 new PlUnit tests in `pack-spse4-server` covering
  anon-denied, happy path with auth, ACL-denied wrong mt, 404 on
  missing task, 400 on invalid status, 400 on missing field, and
  broadcast-fires verification.

### Changed

- `pack-spse4-server` version bumped to 0.2.1; `/health` now reports
  `version: "0.2.1"`.

## v0.2.0 — 2026-05-09

The collaboration layer is functional end-to-end: a task created in one
browser tab now shows up in another within one poll cycle.

### Added

- **`pack-spse4-core`**: every mutation predicate now fires a
  `broadcast(spse4(Event))` event. New event vocabulary:
  - `task_added(Mt, Id, Props)`
  - `task_removed(Mt, Id)`
  - `task_property_changed(Mt, Id, Key, Value)`
  - `edge_added(Mt, From, Kind, To, Props)`
  - `edge_removed(Mt, From, Kind, To)`

  Re-asserting an idempotent edge does **not** re-broadcast `edge_added`.
  Retracting an absent edge succeeds silently and does not broadcast.
  Retracting a task with incident edges broadcasts an `edge_removed`
  event for each edge plus a single final `task_removed`.

- **`pack-spse4-server`**: REST mutation endpoints
  - `POST /tasks`  body `{mt, id, label, status[, props]}` — 201 / 400 / 401 / 403
  - `DELETE /tasks/<mt>/<id>`                              — 200 / 401 / 403 / 404

  Both endpoints require authentication for writes (returns 401 if anon)
  and enforce the per-microtheory write ACL (returns 403 if denied).
  Successful mutations propagate via the existing broadcast → `/events`
  poll relay; clients see them on the next poll cycle.

- **`spse4-web`**:
  - "+ Task" button in the toolbar opens a modal for adding a new task
    (ID, label, microtheory, status). Keyboard shortcut: `n`.
  - "Delete" action button in the side panel removes the selected task
    (with `confirm()`). Cascade-removes incident edges via
    `task_retract` semantics.
  - `API.createTask` and `API.deleteTask` clients matching the new REST
    endpoints, with auth-aware fetch and structured error handling.

- **Tests**: 9 new PlUnit tests in `pack-spse4-core` covering the
  broadcast event vocabulary; 6 new tests in `pack-spse4-server`
  covering POST/DELETE happy paths, ACL denial, anon denial, 404 on
  missing task, and full POST→DELETE round-trip with broadcast
  verification.

### Fixed

- **`pack-spse4-core` `task_retract/2`**: the v0.1 implementation had
  a latent bug where `forall(ist(Mt, edge_property(...)), true)` was a
  no-op (the body `true` doesn't retract anything). Edge-property
  facts were therefore being orphaned when their edges' parent task
  was retracted. The new implementation delegates incident-edge
  cleanup to `edge_retract/4`, which retracts both the edge and its
  edge_property facts.

- **`pack-spse4-server` `event_mt_/2`**: the v0.1.29 pattern table
  expected event shapes (`task_added/5`, `task_status/4`) that did
  not match the events any code in the project actually broadcast.
  Updated to match the v0.2.0 event vocabulary above.

### Notes

- Live updates currently use polling (`/events`, 3-second interval).
  WebSocket push is deferred to v0.2.1 as a transport-only upgrade —
  the broadcast → relay infrastructure is already in place.
- The `spse4-mode.el` Emacs mode and the multi-instance broadcast
  demo remain on the v0.2.x roadmap.

## v0.1.29 — 2026-04-23

- Server trio first leg: `pack-spse4-server` (Pengines + WebSocket
  transport + basic auth + per-microtheory ACL) and `spse4-web`
  (Cytoscape.js client) both functional.
- License updated from MIT to GPLv3 across all packs.
- `locate_web_dir_/1` runtime/load-time bug fixed: snapshot
  `prolog_load_context(directory, _)` into a dynamic `script_dir_/1`
  fact at load time inside a `:-` directive.

## v0.1 — 2026-04-22

- Initial release: five Prolog packs, ~3,900 lines, 79 PlUnit tests.
- `pack-allen`, `pack-mt-store`, `pack-pddl`, `pack-spse4-core`,
  `pack-spse4-scheduler`.
- Single-session pair-programming development; twelve tarballs,
  v0.1.0 → v0.1.12.
