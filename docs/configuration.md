# Configuration

The native app now opens **Settings → Libraries** for library selection
(which is also the library MCP answers for), transfers and recovery. See [Libraries and application setup](library-management.md)
for those flows, independent app/library locations, and verified moves. The
configuration and beside-app layouts below remain available for existing installs
and explicit CLI use.

**Settings → App preferences → Pause indexing during queries** is off by default.
When enabled, indexing and library maintenance yield while interactive queries
run, including agent queries. Sustained use can delay indexing. The toggle is
saved with the library and applies without restarting; switching it off resumes
paused work. Cached views still retain their results throughout an ingest with
either setting.

The default file is `archive.toml`; override it with `--config` or `PHAROS_CONFIG`. Paths may use `~`.
Relative paths (`data_dir`, `catalog_path`, `archive_root`, `staging_root`,
`executable`, and source `path`s) resolve against the directory containing the
configuration file, not the working directory. `~` and absolute paths are used
as written.

```toml
data_dir = "~/Library/Application Support/Pharos"
catalog_path = "~/Library/Application Support/Pharos/catalog.sqlite3"
staging_root = "~/Library/Application Support/Pharos/staging"
staging_cap_bytes = 2000000000
archive_root = "/Volumes/euclid/Pharos"
volume_id = "uuid:PASTE-THE-REPORTED-UUID"
api_token = "a-long-random-local-token"
# Used only by the optional Finder-launched macOS wrapper.
# `launch.sh` maintains this automatically for the packaged Go service.
# executable = "/absolute/path/to/Pharos.app/Contents/MacOS/pharos"
host = "127.0.0.1"
port = 8765

package_cap_bytes = 100000000

cpu_idle_ceiling = 0.35
io_mbps_ceiling = 25.0
yield_poll_seconds = 2.0

# tl1_url = "http://127.0.0.1:8781/archive/v1"
# Prefer PHAROS_TL1_TOKEN rather than storing this value.
# tl1_token = "..."
# Unused: GitHub is read through the gh tool's own login.
# github_token = "..."

[[sources]]
name = "tl1"
kind = "tl1"
path = "~/.tl1/registry.json"
account = "local"

[[sources]]
name = "conductor"
kind = "conductor"
path = "~/Library/Application Support/com.conductor.app"
account = "local"

[[sources]]
name = "codex"
kind = "codex"
path = "~/.codex"
account = "local"
```

Source paths are explicit opt-ins. A missing or unreadable source is recorded as failed/stale; the service never claims freshness after a failed read. The internal catalog contains searchable cache, protection state, cursors, queues, and receipts. The authoritative retained evidence and its primary package manifest live under `archive_root`.

For a new app installed in Applications, **Create a library** defaults to a
dedicated folder under `~/Library/Application Support/Pharos/Libraries/`. Catalog,
captures, staging files and preserved data stay together outside Applications.
Existing `archive.toml` installations can be adopted without moving their data.
The example above shows a legacy split layout; set `volume_id` when preserved
data lives on a separate drive.

## Layout preferences

**Settings → Layout** brings the macOS menu bar, header, and Quick
Stats editors together in expandable cards. Each editor saves changes immediately
with the library and has its own **Reset to default** action.

The **macOS menu bar** card controls whether the Mac app appears in your menu bar,
which items its menu contains, and their order. Expand the card to arrange items
and separators using its preview and toolbox. All offered items default on;
remove any optional item to the toolbox to keep a smaller menu. The launch
update enables the previously optional items once, preserving the menu's
visibility, usage period, and existing item order. Later customizations persist.

The **Quick Stats** card previews the actual header menu with live library values.
Drag metric rows up or down and time-period columns left or right in the table.
Drop a row or column in its toolbox to hide it; drag it back or click its name
to add it again. The toolbox shows the same rows and columns, including their
values. Click a handle for move and Remove actions. Alt+Up/Down moves rows,
Alt+Left/Right moves columns, and Delete returns an item to the toolbox.
Keep at least one metric and one time period. **Clickable Quick Stats** defaults
on and lets each supported value open its analysis for the selected period.
The separate **Auto** refresh option defaults off.

Additional rows are available in the toolbox: active conversations, messages,
your messages, agent replies, tool calls, delegated runs, failed calls, failure
rate, active repositories, recorded tool time, estimated agent time, and estimated
active time. Existing layouts and reset defaults stay compact. Conversation counts
fold delegated work and continuations into the top-level conversation; mirrored
transcripts count once. Tool time sums recorded durations, which can overlap and
include waits; its tooltip reports timing coverage. Agent time sums top-level
session time, while active time counts overlapping sessions once, using the saved
turn gap. Missing coverage displays an em dash.

Optional columns include **5m**, **15m**, **Yesterday**, **This week**, and **This
month**. Calendar periods use the service's local timezone, weeks start Monday,
and Yesterday ends at the following local midnight, including daylight-saving
changes. Short-window token, cost and carbon totals are estimates from hourly
usage buckets. Supported drill-down links retain the displayed interval.

### Header controls

Expand **Header** to configure the tools to the right of the page tabs.
Drag buttons from **Toolbox** into the header preview, and drag them left or
right to reorder them using the small handles below each control. Click a
toolbox button to add it, or click a handle for move and Remove actions. With
a handle focused, Alt+Left/Right moves its control and Delete returns it to the
toolbox. Settings stays available in every layout.

The default header is **Back only**, **Library status**, **Quick Stats**,
**Ask Pharos**, **Send feedback**, and **Settings**, in that order. Back/forward,
Search, Data updates, Data Guide, theme, navigation bar, and agent annotations
remain available in the toolbox. **Back only** replaces the back/forward combo,
and **Index changes only** replaces the library group with just Index changes.
Clicking either variant keeps the existing position; dragging chooses its new
position. **Reset to default** restores the default arrangement.
Changes apply immediately and are saved with the library, including when it
moves between Macs. The launch update resets every library's header to this
arrangement once; customizations made afterward survive restarts and Mac changes.

The same update enables clickable Quick Stats, agent-event and message-label
reader highlights, and uncertain related work once for existing libraries.
These remain configurable; reader URLs retain their explicit highlight choices.
Uncertain relationships remain marked as lower confidence. **Pause indexing
during queries** continues to default off.

## Logs and crash reports

When a page stays blank, or Pharos stops, open **Settings → Logs** (or
**Logs & crash reports** in the menu bar). Its sidebar
lists one page per source and marks with an error or warning icon each source
that recorded something in the last day (crash reports: the last week):

| Source | What it holds | Written by |
|---|---|---|
| Page errors | Uncaught errors, failed and stalled requests, scripts that did not load, and web processes that stopped | the page (`page-errors.js`) and the app |
| Slow & failed requests | Requests that took 3 s or more, returned an error, or panicked (with the stack), and requests running now | the service |
| Service output | The library service's stderr by run; a run that panicked or exited with an error is a crash | the app's broker |
| App output | Everything the app and its services printed, by launch | the Mac app |
| Background work | Operations on this Mac that failed or were interrupted in the last week | the operation journal |
| Crash reports | macOS reports for Pharos processes and the web processes the app started | macOS (`~/Library/Logs/DiagnosticReports`) |

**Overview** lists the marked sources first. **Copy report for an agent** copies
their recent entries, stacks and crashed threads, with the paths of the full
logs, which live in `~/Library/Application Support/Pharos/logs` (`app.log`, and
per library `library-<id>/service.log`, `page-errors.jsonl` and
`requests.jsonl`). Logs stay on this Mac and are bounded: a log over 4 MB starts
a new file and keeps one previous file.

## Portable library

A portable library keeps everything Pharos has indexed in one directory,
typically on an external drive that moves between Macs. Pharos.app itself runs
from Applications. The drive holds only the library:

```text
/Volumes/euclid/Pharos/
  library.toml             # relative paths resolve against this directory
  catalog/catalog.sqlite3
  preserved/               # archive_root
  staging/
```

From a source checkout (development builds), create or upgrade one with:

```sh
macos/install-library.sh /Volumes/euclid/Pharos
```

With a downloaded release, install Pharos in Applications. Create the library
on the drive from the setup guide (storage: an attached SSD), or from
**Settings → Libraries → Create a library…**.

The script builds `Pharos.app` into the directory and runs
`pharos init-library DIR` there unless `library.toml` already exists. A
rerun replaces only the app; the configuration and catalog are left alone. It
refuses while any process from that app bundle is running (the app, its service,
or an MCP server an agent client started), because replacing a running
executable can kill it mid-write, and when the directory's parent does not
exist, which usually means its drive is not mounted. Pharos.app itself normally
runs from Applications (see [Running from an external drive](#running-from-an-external-drive)),
which a reinstall does not disturb; quit it to pick up the new build.

`init-library` never overwrites an existing `library.toml`. It creates the
catalog, `preserved/`, and `staging/`, and writes a configuration with:

- `library = true`, which enables the guards below;
- `catalog_path = "catalog/catalog.sqlite3"`, `archive_root = "preserved"`, and
  `staging_root = "staging"`, all relative;
- `volume_id` pinned to the volume holding the directory (see
  `pharos volume-id DIR`);
- a new random `api_token`, `host = "127.0.0.1"`, and `port = 8766`, which
  leaves the default 8765 to a per-user install so both can run on one Mac;
- reclamation disabled, and no sources.

**Discovery.** The app uses `library.toml` beside `Pharos.app` when it exists
(running from a copy on the Mac, see below) and otherwise the per-user
`~/Library/Application Support/Pharos/archive.toml`. The bundled CLI does the
same when neither `--config` nor `PHAROS_CONFIG` is given (also through a symlink
to it), so
`/Volumes/euclid/Pharos/Pharos.app/Contents/MacOS/pharos ingest` needs no
flags. Any other executable still defaults to `./archive.toml`.

**Guards.** Before a library's catalog is opened, every command (`serve`,
`ingest`, `health`, and the rest; `mcp` before each request it answers from the
catalog itself, see [MCP access](#mcp-access)) checks that:

- the library directory is on the volume that `volume_id` pins, so a clone or
  backup of the drive is not mistaken for the original and silently diverges.
  A folder copy also has a different writable identity. Use **Restore a backup**
  or `pharos library-recover` when restoring or moving data by copying; changing
  `volume_id` alone does not make a copy safe to open. A rename on the same
  volume preserves its identity;
- the catalog exists. A missing catalog usually means its drive is not mounted,
  so it is an error rather than an invitation to start an empty one. To start
  over deliberately, move `library.toml` aside and run `init-library` again.

Configurations without `library = true` are unaffected: there `volume_id` only
marks `archive_root` as the wrong volume in health, and a missing catalog is
created on first use.

**Catalog schema version.** Every catalog records the schema version it was last
opened with. A build refuses to open a catalog newer than it supports and leaves
it unchanged, so an older Pharos (for example a per-user install on another Mac
pointed at the library) cannot rewrite what a newer one wrote. Open it with the
app from the library, or upgrade the other build.

**Sources.** Source locations differ per Mac, so `init-library` configures none;
each Mac keeps its own in `hosts/<host-id>.toml` inside the library (see
[Adding a Mac](#adding-a-mac)). `[[sources]]` in `library.toml` apply on every
Mac, which suits sources stored with the library, such as a ChatGPT export at a
relative path. `~` paths resolve in the home directory of whichever Mac runs the
service, and a source whose path is missing on that Mac is recorded as failed
rather than treated as empty.

## Moving an existing install onto a drive

A per-user install (`archive.toml` with its catalog beside it, normally in
`~/Library/Application Support/Pharos`) becomes a portable library
without re-indexing:

```sh
macos/install-library.sh /Volumes/euclid/Pharos \
    --adopt "$HOME/Library/Application Support/Pharos/archive.toml"
```

The script builds `Pharos.app` into the directory and then runs
`pharos init-library DIR --adopt CONFIG` where it would otherwise run
`init-library DIR`. The command also runs on its own; `install-library.sh DIR`
later adds the app and keeps the adopted `library.toml`. Adopting is
`init-library` with an existing catalog, hence the same command: the same
`library.toml`, the same refusal to replace one. It must run on the Mac that
built the catalog, since that Mac becomes the owner of everything indexed so
far. The old install is only read, so its app can keep running meanwhile and
remains a fallback afterwards.

What it does, in order:

1. **Checks** before creating anything: `DIR` holds no `library.toml`, no
   `catalog/catalog.sqlite3` and none of its `-wal`, `-shm` or `-journal` files
   (SQLite would replay a leftover `-wal` onto the new catalog), and no host
   file for this Mac; `DIR`'s parent exists (a missing `/Volumes/euclid` means
   the drive is not mounted, and it is never created on the startup disk);
   `CONFIG` is not already a library, and its catalog exists and is not newer
   than this build; `archive_root` neither contains `DIR` nor lies inside it,
   compared by inode so that symlinks and case do not hide it; this Mac's host
   ID comes from its hardware UUID right now, not from a fallback (see below);
   and `DIR`'s volume has room for the catalog, the preserved packages, and a
   margin of 5% of the catalog or 2 GB, whichever is larger.
2. **Copies the catalog** with SQLite's online backup API from a read-only,
   query-only connection, as one snapshot: the backup runs inside a single read
   transaction on the old catalog, so what the old service commits meanwhile
   neither restarts the copy nor appears in it, while everything it had
   committed, including what is still only in `catalog.sqlite3-wal`, is
   included. Progress (bytes, rate, time left) goes to stderr, and the copy's
   disk I/O runs in the utility tier, as captures do. The copy is written to
   `catalog/catalog.sqlite3.adopt-partial` and flushed with `F_FULLFSYNC`.
3. **Migrates the copy.** It records this Mac as the owner of the rows indexed
   before hosts existed (a catalog that host-aware code has already opened
   keeps the owner it has), rather than leave that to whichever process opens
   the library first, perhaps an MCP call on another Mac. Then it opens the copy
   as the service would, so the migrations (hosts, schema 5, and the rest) run on
   the copy only, and runs `PRAGMA quick_check` on it; anything but `ok`
   fails the adoption. `--full-check` runs
   `integrity_check` instead, which takes 1.7–1.9 times as long; what it adds,
   matching index entries to rows, is something a page-for-page copy cannot
   break.
4. **Copies `archive_root`** into `preserved/`, from where it points if it is
   a symlink, keeping hard links (packages link their blobs; where the
   platform reports no link identity each file is copied) and verifying
   each file's size. Files already there with the same size are kept and
   linked like the rest. If `archive_root` is missing (its drive not mounted),
   nothing is copied and the summary says so; if it already is the library's
   `preserved/`, nothing needs copying; if it is on the library's volume, the
   summary says that too.
5. **Writes this Mac's `hosts/<host-id>.toml`** with the install's `[[sources]]`
   exactly as written: names, kinds, `~` paths, `enabled`, `account`, and other
   options. Only a relative path changes, to the absolute path it meant (or
   `~/...`), since relative paths in a host file resolve against the library.
   With the host file in place the Mac is not offered onboarding.
6. **Commits.** It renames the copy to `catalog/catalog.sqlite3`, writes
   `library.toml` last, loads the library back, and runs its guards.

`library.toml` is the one `init-library` writes: relative locations, a
`volume_id` pinned to the drive, port 8766, a new `api_token`, reclamation off,
and no sources. From the install it carries over `package_cap_bytes`,
`upcoming_days`, and `eligible_days`, and, when set, `snooze_days`,
`staging_cap_bytes`, `cpu_idle_ceiling`, `io_mbps_ceiling`,
`yield_poll_seconds`, `capture_snapshot_generations`, and
`capture_compress_after_days`. The rest does not
carry over, and the summary lists what was set:

- locations (`data_dir`, `catalog_path`, `archive_root`, `staging_root`,
  `capture_root`), `volume_id`, `executable`, `host`, `port`, and `api_token`
  describe the install rather than the library;
- `enable_reclamation` and `release_hook_proven` stay `false`: reclamation has
  to be proven again against the library's archive;
- `tl1_url` names a hook on this Mac, and `tl1_token` and `github_token` are
  secrets that should not travel on a drive; set `PHAROS_TL1_TOKEN` and
  `GITHUB_TOKEN` for the service instead.

**If it fails.** An error or Ctrl-C removes everything the attempt created:
the partial copy, preserved packages it copied, the host file, the catalog,
`library.toml`, and the directories it made, down to `DIR` itself if it made
that. `install-library.sh --adopt` also removes the `Pharos.app` it just built.
`DIR` then holds no library that the guards or the app would accept. Ctrl-C
stops the copy at once, but migrations cannot stop midway, so there it takes
effect after them; a second Ctrl-C kills the process, which, like a crash,
leaves at most `catalog.sqlite3.adopt-partial` (with `-wal`/`-shm`) for the
next attempt to delete. The old catalog file is never written: it keeps its
inode, contents, and schema version. Like any SQLite reader, the copy updates
the old catalog's `-shm` index, and it leaves an empty `-wal` and a `-shm`
beside a catalog whose service is not running; that service uses them the next
time it starts.

**Host ID.** Adopting makes this Mac the owner of everything indexed so far and
names its host file after its host ID, so it refuses to proceed when the ID is
not the one this Mac's hardware UUID gives, for example when `ioreg` did not
answer and Pharos fell back to `host.json` or the hostname. Try again, or set
`PHAROS_HOST_ID` explicitly to the ID to use.

**Timing.** Measured with a 7.8 GB synthetic catalog on a Mac Studio (M3 Ultra)
while other benchmarks kept its internal SSD busy: copying between folders on
the internal SSD ran at 0.3–0.9 GB/s, also with 1.8 GB of the catalog still in a
live WAL, and onto an APFS disk image stored on that SSD at 0.03–0.45 GB/s.
Migrations took 1–9 s. `quick_check` took 73–88 s right after the copy (180 s
under the heaviest load, 29–31 s when repeated with the file cached), and
`integrity_check` 162 s. For a 43 GB catalog, expect 1–3 minutes of copying to
a fast drive and 7–8 minutes of checking (about twice that with
`--full-check`), longer while the Mac is busy. While the copy runs, the old
service's checkpoints cannot get past its snapshot, so the old catalog's WAL
grows by whatever that service indexes meanwhile; quitting the old app before
adopting avoids that.

**For the per-user install on this Mac and the drive `euclid`:**

```sh
cd path/to/pharos   # this repository
# 1. Adopt. The old Pharos may keep running meanwhile.
macos/install-library.sh /Volumes/euclid/Pharos \
    --adopt "$HOME/Library/Application Support/Pharos/archive.toml"
# 2. Quit the old Pharos (both apps share a bundle ID, so macOS may otherwise
#    bring it forward instead). Its service, and MCP servers agent clients
#    started with its configuration, show up here until they stop:
pgrep -fl 'Pharos/archive.toml|dist/Pharos.app' || echo "old Pharos stopped"
# 3. Open the library's app. It serves the library on port 8766 and resumes
#    indexing this Mac's sources where the copy left off.
open /Volumes/euclid/Pharos/Pharos.app
```

4. In each agent client's MCP settings, replace the command of the Pharos
   server (`…/pharos --config …/archive.toml mcp`) with
   `/Volumes/euclid/Pharos/Pharos.app/Contents/MacOS/pharos mcp` (see
   [MCP access](#mcp-access)).

**The old install afterwards.** Keep it as a fallback until the library has
served you for a while; it receives nothing new once its app is quit. Do not run
both apps: they share a bundle ID, and both would index the same sources into
separate catalogs. To fall back, quit the library's app and start the old one
(for example with `launch.sh`); it catches up from the sources on its next sync,
for whatever they still hold (Claude Code deletes transcripts after 30 days by
default). To remove it, delete `catalog.sqlite3` and its `-wal`/`-shm` in
`~/Library/Application Support/Pharos`, which is nearly all its space,
then the rest of that folder, `archive_root`'s original if it was copied into
`preserved/`, and any LaunchAgents installed from `macos/launchd` with its
configuration.

## Adding a Mac

Plug the drive in and double-click **Add This Mac.command** beside `Pharos.app`
(it opens in Terminal; macOS may first ask to let Terminal use files on a
removable volume). The same step from Terminal is:

```sh
/Volumes/euclid/Pharos/Pharos.app/Contents/MacOS/pharos add-this-mac
```

It lists the conversation sources it finds on this Mac (below), asks before
adding the new ones to this Mac's `hosts/<host-id>.toml`, captures them onto the
drive, says when the drive is safe to eject, indexes them, and prints the MCP
command for this Mac's agent clients. `--yes` adds without asking;
`--capture-only` stops after the capture so indexing can run later on any Mac.
Ctrl-C stops safely, and running it again resumes. Run it again whenever you
want the library brought up to date: it adds sources that appeared since, and
captures and indexes only what changed.

The app offers a guided setup after library configuration, and the first time
a library is opened on another Mac. It first asks how to find the history:

- **Look in the usual places** (recommended) checks the folders below for every
  tool found here and lists what each holds. **Which places?** lists those
  folders, from the provider registry.
- **I'll tell Pharos where to look** asks which tools you use (**More tools**
  holds TL1 and Conductor, which most people don't use), with each tool's usual
  folder filled in to keep or change, and then checks only the folders named
  there: not the usual places, not the variables that move them, and not the
  count of new history in the usual places (`"only_locations": true`). A
  folder chosen because it holds the history (Claude's `projects`, Zed's
  `threads`, Cursor CLI's `chats`) is read as the folder above it. TL1's
  registry names each project's `tl1.json`, which is read too.
- **Import an export** adds a ChatGPT or Claude.ai export (below).

Setup lists the tools in the registry's `Setup` order, Cursor and Cursor CLI as
one tool. A tool marked `OfferWhenFound` (TL1, Conductor) is listed only when it
is found on this Mac. Either way, Pharos never searches the rest of the home
folder and never enters a folder that macOS guards with a permission prompt
unless you name it: Desktop, Documents, Downloads, iCloud Drive and other cloud
storage, other apps' containers, Mail, Messages, and other volumes.

| Kind | Where Pharos looks |
| --- | --- |
| Claude Code | `$CLAUDE_CONFIG_DIR/projects`, `~/.claude/projects`, `~/.config/claude/projects`, and any `~/.claude*/projects` (for example `~/.claude-work`) that holds transcripts |
| Codex | `$CODEX_HOME` and `~/.codex`, when they have `sessions/` or `archived_sessions/` |
| Antigravity | `~/.gemini/antigravity` (the app), `~/.gemini/antigravity-cli` (`agy`), `~/.gemini/antigravity-ide`, and any other `~/.gemini/antigravity*` folder with a `brain/` of conversations except `~/.gemini/antigravity-backup`, a copy of an app's conversations; each is its own source of kind `antigravity` |
| Conductor | `~/Library/Application Support/com.conductor.app`, when a database at its top level has session and message tables (only table names are read) |
| TL1 | `~/.tl1/registry.json`, or for TL1 releases before it `~/.tl1/workspaces.json`; installations in a temporary directory or with missing files are skipped, as the TL1 adapter does |
| Copilot CLI | `~/.copilot`, or `COPILOT_HOME`, when it has a `session-state` folder; each `session-state/<id>/events.jsonl` (or an older release's `session-state/<id>.jsonl`) is a session |
| OpenCode | `~/.local/share/opencode`, or `$XDG_DATA_HOME/opencode`; each session in its `opencode*.db` databases is a session |
| OpenClaw | `~/.openclaw` or `$OPENCLAW_STATE_DIR`; native `agents/<agent>/agent/openclaw-agent.sqlite` databases and legacy `agents/<agent>/sessions/*.jsonl` transcripts |
| Hermes Agent | `~/.hermes` or `$HERMES_HOME`; `state.db` and named `profiles/<name>/state.db` databases |
| Cline | `~/.cline/data`, `CLINE_DATA_DIR`, or `$CLINE_DIR/data`, when it has a `sessions` folder; each `sessions/<id>/<id>.messages.json` is a session |
| VS Code Copilot | the `User` folder of VS Code, VS Code Insiders, VSCodium or Positron under `~/Library/Application Support`; each chat session (`workspaceStorage/<hash>/chatSessions/<id>.jsonl`, an older release's `.json`, or a window without a folder's in `globalStorage/emptyWindowChatSessions`) is a session |
| Cursor | `~/Library/Application Support/Cursor/User`; each composer with a message in `globalStorage/state.vscdb` is a session |
| Cursor CLI | `~/.cursor`, when it has a chat (`chats/<hash>/<chat>/store.db`); each chat is a session |
| Zed | `~/Library/Application Support/Zed`, when `threads/threads.db` holds a thread; each thread of Zed's agent is a session |
| ChatGPT | nothing on disk: export your data from ChatGPT, then **Import an export** (or add a `chatgpt` source) for the downloaded ZIP, the folder it unzips to, or one of its conversation files |
| Claude.ai | Export chat transcripts from Claude.ai, then **Import an export** (or add a `claude-ai` source). Claude Desktop’s local conversation selections are a separate **Claude Chat settings** source. |
| Claude Chat settings | `~/Library/Application Support/Claude` (or its `Cache/Cache_Data` folder): cached conversation UUIDs, selected models, effort levels and thinking modes; no chat text, credentials, quota or token counts |

The app and its service do not inherit the shell's environment, so Pharos also
reads `CLAUDE_CONFIG_DIR`, `CODEX_HOME`, `COPILOT_HOME`, `XDG_DATA_HOME`, `CLINE_DATA_DIR`, `CLINE_DIR`, `OPENCLAW_STATE_DIR` and `HERMES_HOME` from the login shell (`$SHELL -l -i -c`,
two-second limit, cached for ten minutes). This runs the shell's startup files;
set `PHAROS_PROBE_SHELL=0` in the service's environment to skip it.

For each location the panel shows how many sessions it holds (databases for
Conductor, installations for TL1), their size and date range, and:

- **Retention.** Claude Code deletes transcripts `cleanupPeriodDays` after their
  last activity (30 unless that profile's `settings.json` says otherwise), so
  sync before then.
- **Overlap.** Up to 50 sessions spread from oldest to newest are looked up in
  the library, for example "45 of 50 sampled sessions are already in the library,
  indexed from Mac Studio". A copied `~/.claude` or a Mac the library has seen
  before shows up here.
- Whether it is already configured, and as which source.

The setup guide initially checks only tool presence, without parsing history,
opening databases, or launching a shell. Looking in the usual places then
checks the found tools and their relevant environment overrides, and lists
their folders under **Found on this Mac**, with the tools not found named in
one line. You can exclude folders, and **Add a folder Pharos didn't find**
checks one more for any tool. The review shows locations, estimated
source-file size and what each tool doesn't record (**What each tool records**
has the whole table) before **Add and capture** saves access and copies
history. Checked locations become enabled sources and unchecked found
locations become paused sources; enable those later in Settings → Sources.
The choice is written, atomically, to `hosts/<host-id>.toml` in the library:

```toml
# Pharos sources for MacBook Air (user gbw).
# Host ID: host_…
# These [[sources]] apply only on this Mac and replace any same-named source
# in library.toml. "~" is this user's home directory; relative paths resolve
# against the library directory. Safe to edit by hand.

[[sources]]
name = "claude"
kind = "claude"
path = "~/.claude/projects"
enabled = true
```

The host ID comes from the Mac's hardware UUID and the user name, so two accounts
on one Mac have separate files; `/api/sources` and `/api/probe/status` report it.
Each run records it in `~/Library/Application Support/Pharos/host.json`; if
`ioreg` cannot report the hardware UUID (Pharos waits 2 seconds when a recorded
ID can stand in, otherwise up to 20), Pharos uses the recorded ID rather than
becoming a new host. A successful `ioreg` always wins, so a `host.json` that
Migration Assistant copied to a new Mac is replaced there. With neither, the ID
is derived from the hostname and reported with `"fallback": true`; nothing is
recorded under it (syncs, captures, host files, and claiming a pre-host
catalog fail with "Pharos could not identify this Mac") until a later run
identifies the Mac. The MCP server never waits for this before answering.
`PHAROS_HOST_ID` overrides all of it.
On that Mac, a host file source replaces a `library.toml` source of the same
name; every other `library.toml` source still applies. Toggling a source in
Settings writes whichever file defines it. Hand edits take effect when the
service restarts; accepting in the panel reloads sources immediately.

**Set up later** saves an empty host choice without discovering or capturing
sources, so the guide does not interrupt the next launch. Settings → Sources
lists each source with its tool and whether it is this Mac's or every Mac's,
and offers **Look for sources…** (the usual places and Downloads for ChatGPT and
Claude.ai exports), **Add a folder…** (only
folders you name) and **Import an export…**. Settings does not look in the
usual places or Downloads on its own. A possible export can be reviewed and
imported separately; macOS may ask for access to Downloads. A source in this Mac's host file has **Remove…**,
which deletes its block (`POST /api/sources/<name>/remove`); what was captured
and indexed from it stays in the library. When the host source replaces a
same-named one in `library.toml` (`replaces` in `GET /api/sources`), removing
it brings that one back, as `library.toml` sets it up, and the confirmation
says so. Sources in `library.toml` are removed there.

The generic source-import API checks that the ZIP, folder or file holds the export's
conversations (a ZIP's listing or a folder's names; nothing is parsed) and adds
it to this Mac's host file as an enabled source named for its kind
(`POST /api/sources/import` with `{"kind":"chatgpt","path":"~/Downloads/….zip"}`),
then captures it like any source. Importing the same file again adds nothing.
An export in Downloads may make macOS ask to let Pharos read that folder.

For **ChatGPT**, selecting a ZIP in **Import an export…** uses a managed collection
(`POST /api/chatgpt-imports` with `{"path":"~/Downloads/….zip"}`). Settings → Sources
also offers **Import ChatGPT exports from Downloads**, off by default. It checks
completed ZIPs with ChatGPT's export filename pattern every 15 minutes while
Pharos runs; **Check Downloads now** starts an earlier check. Renamed ZIPs need
manual selection. Allow about 24 hours for the export email; timing may vary.
The collector verifies every ZIP member and conversation shard, excludes account
profile/settings/advertising files, and keeps hashed snapshots in one stable
`chatgpt-imports` source. Stop keeps verified snapshots; Try again can resume
indexing after the download has gone. The reader exposes exported settings,
references, voice transcriptions and local media, with source limitations.
Folder/JSON imports and manually configured sources retain their existing generic
source flow. See [remaining ChatGPT gaps](chatgpt-export-gaps.md) and
[data outside the normalized model](chatgpt-export-unmodeled-data.md).

For **Claude.ai**, choose Claude.ai in **Import an export…** and supply the
manifest JSON, a folder containing the downloaded category ZIPs, a legacy ZIP,
or a conversation JSON file. Pharos opens a resumable collection report. Missing
parts have browser download links; open them in the browser where you are signed
in to Claude, keep the completed downloads beside the manifest, and choose
**Check files again**. You can also name another folder or an exact downloaded
file. **Import an export… → Claude.ai** lists recent jobs after a restart.

Each file is verified before collection. ZIPs are checked to EOF, including CRCs;
nested artifact file inventories are checked against their recorded sizes and
SHA-256 values. Archive contents remain inside their ZIPs. Missing, corrupt,
ambiguous and still-downloading files remain visible, and collected parts survive
an interrupted run. Multiple matching browser downloads require choosing the
intended file explicitly. A candidate older than the export timestamp is not
selected automatically. Filename/date matches establish a candidate, not proof
of account membership when Claude supplies no checksum.

Pharos never downloads or keeps Claude's `light_metadata` category: the
account's name, email address, phone number (`users.json`) and sign-in
history (`login_history.json`). Those parts are listed as not kept and do not
make an export incomplete. If another ZIP contains either file, as older
single-ZIP exports do, the collected copy leaves it out; a ZIP with nothing
else is not kept.

**Capture and index conversations** uses the existing capture/index workflow.
Projects, memory, artifacts, reflections and cloud transcripts are indexed as
source documents/conversations; unknown ZIP categories remain retained evidence. It preserves the
existing account identity configuration and records native account UUIDs as
metadata. It does not infer missing project associations or token usage. A set
without a manifest has unknown completeness; an incomplete manifest remains
incomplete even when its available conversations can be indexed. Later exports
add snapshots to one stable source, and absent records do not delete history.
Snapshots are ordered by the manifest's creation time, or without a manifest by
the downloaded file's modification time, never by when Pharos collected it.

**Importing Claude exports from Downloads.** The Settings → Sources switch
**Import Claude exports from Downloads** is off by default
and applies to this Mac and this library only. The setting and the watch's
progress live in this Mac's private Application Support state beside the
download links, so moving the library to another Mac never starts reading that
Mac's Downloads. Turning it on needs macOS, where Pharos can open links.

**Open download links in** chooses the default browser or one profile of an
installed Chromium-family browser (Chrome, Brave, Edge, Vivaldi, Chromium).
Pharos lists profiles from each browser's `Local State` file, and only after the
watch is turned on. With several signed-in profiles, choose the one signed in to
Claude: a link opened in another profile delivers nothing. Pharos remembers, per
Claude account (the UUID in the export's links), the profile whose download
actually arrived. That account's later exports open there, even if the general
choice differs, so two Claude accounts in two profiles each keep their own.

**Request a daily Claude export** appears in the Claude.ai import screen and
the Downloads import section. **Copy daily export prompt** supplies a starter
prompt for Claude Desktop to set up a daily 9 AM task using browser access.
It asks for the rolling last 30 days, recalculated on each run; if Claude's
export screen has no date filter, it asks for a full export instead. The prompt
asks Claude to test an export request, verify scheduled browser access, and
explain any requirements to keep apps open or stay signed in. Scheduling and
browser access depend on the user's Claude account and setup; copying the
prompt does not create a task in Pharos or Claude. For a complete starting
archive, request all history before using a rolling window.

This follows Anthropic's [export instructions](https://support.claude.com/en/articles/9450526-export-your-claude-data)
and [scheduled-task guidance](https://support.claude.com/en/articles/13854387-schedule-recurring-tasks-in-claude-cowork).
The export instructions do not document a date filter, so the prompt checks
the options available rather than promising a 30-day export.

You can also request the export yourself: in Claude, open Settings → Privacy
→ Export data. Each day an export email arrives, use its link to download the
manifest into Downloads within 24 hours. Keep the Downloads import switch on,
Pharos running, and the selected browser profile signed in to Claude. Pharos
then:

1. lists the top level of `~/Downloads` every 15 minutes, 30 seconds after it
   starts, and when you choose **Check Downloads now**. It opens only files
   named like Claude's manifest (`manifest-<account-uuid>-….json`). A file counts
   only if it parses as an export manifest with a creation time, every part is
   named like `conversations-000.zip`, and every link has Claude's export shape
   (`https://claude.ai/export/<account-uuid>/download/<token>`, nothing else).
   Exports created more than 24 hours earlier are ignored, since their links
   have expired. Other files in Downloads are never opened.
2. starts an import job and collects any parts already downloaded.
3. opens the next missing part's link in the chosen browser profile, in the
   background (`open -g`), and checks every five seconds until that ZIP finishes
   arriving in Downloads. Browser
   copies such as `frames-000 (1).zip` match; files older than the export are
   ignored, and among several matches the one downloaded within the links' 24
   hours wins. Pharos records each link before opening it and never reopens one
   on its own, because links may work only once.
4. after the last part, captures and indexes the source (`claude-ai-imports`).

The section shows when an export is waiting for another capture or index to
finish, collecting files, or indexing its conversations. Its file total comes
from the manifest, excluding account records; completed collection is shown
before indexing finishes. Collection resumes automatically when the library
is free: a waiting export interrupts nothing, but no scheduled index or
background update starts ahead of it.

After collection, each export reports its ingestion stage: preserving the
collected files, checking for changes, adding conversations, or saving the
index. The progress counts workspaces processed, conversations and messages
written, and records already current in the catalog. These describe the source
ingestion pass, which includes earlier exports; they are separate from the
export's collected-file count. An ingestion failure pauses with **Try again**
and keeps the collected files.

**Claude.ai workspaces in your library** shows source totals and links to its
recently active workspaces, including while ingestion is in progress. Each
Claude.ai conversation is grouped into a workspace. **Browse all Claude.ai
workspaces** opens Search filtered to Claude.ai exports across all dates, so
older imported conversations are included.

If no file arrives within three minutes of opening a link (longer while a browser download is in
progress), the export pauses and names the profile it used. **Try again in**
reopens, one at a time, every link whose part has not been collected, in the
profile you pick; this also resumes a stopped export. **Stop** ends the export
at once, even mid-collection, keeping what was collected. Removing the manifest
from Downloads stops its export too. An export whose links expire first is
marked expired. The section keeps the 20 most recent finished exports. A busy library delays collection without
pausing it. If macOS refuses access to Downloads, the section says so; allow it
in System Settings → Privacy & Security → Files and Folders.

The watch also appears through `GET /api/claude-imports` as `watch` (`enabled`,
`available`, `folder`, `problem`, `browser`, `browsers`, `exports`).
`POST /api/claude-imports/watch` takes `{"enabled": true|false}`, `{"browser": KEY}`
(`""` is the default browser), `{"action": "check"}`, or
`{"id": EXPORT_ID, "action": "retry"|"stop"}` with an optional `browser` for retry. The
command-line `watch` below is separate and never opens links.

The catalog-free command-line interface produces JSON:

```sh
pharos --config /path/to/library.toml claude-import collect /path/to/manifest.json
pharos --config /path/to/library.toml claude-import status
pharos --config /path/to/library.toml claude-import collect --job JOB_ID /path/to/downloaded/file.zip
pharos --config /path/to/library.toml claude-import watch /path/to/claude-export-inbox
pharos --config /path/to/library.toml claude-import compact --prepare
pharos --config /path/to/library.toml claude-import compact --apply PLAN_ID
```

`collect` also accepts a folder or several ZIP/JSON paths. Put flags before paths;
`--name NAME` chooses a different stable source collection. `collect` returns an
error status when parts are missing while still printing the durable job. `watch`
checks an explicitly selected folder every five seconds (`--interval 10s` changes
this), collects new manifests and repairs their jobs when downloads arrive. Stop
it with Ctrl-C. It requests no exports and performs no unattended authenticated
website calls. Indexing continues through the normal enabled-source workflow.
The authenticated local API exposes the same jobs through `POST /api/claude-imports`
(`paths`, optional `id` and `name`), `GET /api/claude-imports`, and
`GET /api/claude-imports?id=JOB_ID&name=NAME`. POST returns acceptance; poll the GET
response's `run` and the saved job for completion. Closing the UI does not stop
collection. `POST /api/claude-imports/cancel` requests cancellation.

The explicit `compact` command plans and verifies source-unit replacements;
`--prepare` also migrates legacy parts additively. Review its returned plan, then
apply its ID with services using that library closed. Apply removes only verified
managed native parts; Downloads, captured native copies, pins and backups remain.
Incomplete jobs stay protected. Graph-only retirement requires newer Pharos
readers (library descriptor 2, capture manifest 9). See [source units and
compaction](claude-export-storage.md) for the format, recovery and remaining
metadata-scan limits. Automatic cleanup is not enabled.

Collected snapshots and credential-free receipts live in
`<capture_root>/.claude-imports/<host-id>/<source-name>/snapshots/`. Expiring download
links and original URL-bearing manifests stay in the importing Mac's private
Application Support state, outside captures and library backups. Moving the
library to another Mac retains its data; download links may need the original
manifest again. Default bounds are 10,000 input parts, 100,000 ZIP entries, 1 GiB
per expanded member, 32 GiB expanded per ZIP, 16 GiB compressed per part, and
64 GiB retained per named collection, with the normal free-space margin. Bounds
fail visibly. Keep separate export snapshots in separate folders so identical
provider filenames cannot silently select a different export.

After adding sources the panel captures them onto the library straight away
(see [Capture](#capture)), showing each source's files and bytes as they are
copied, then says how much it captured, for example "Captured 4.3 GB from
MacBook Air. You can eject euclid now; indexing can finish now or later on any
Mac." **Index now** indexes those captures (see [Indexing
captures](#indexing-captures)) with per-source progress; **Later** leaves them
to be indexed from Settings → Background Processing (see below), on this Mac or any other. Either
step can be left to run in the background: the header shows its progress, and
a message says when it finishes.

Probing from the command line:

```sh
pharos probe                              # JSON report; changes nothing
pharos probe --accept claude,codex        # add candidates by suggested name
pharos probe --accept claude=claude-mbp   # ...under another source name
pharos probe --accept-all                 # add every recommended candidate
```

The API equivalents are `GET /api/probe/status` (cheap; includes
`needs_onboarding`), `GET /api/probe`, and `POST /api/probe/accept` with
`{"accept": ["claude"], "decline": ["codex"], "names": {"claude": "claude-mbp"}}`.
The guided UI uses `GET /api/probe/status?discovery=none` and the lightweight
`GET /api/probe/tools` presence check, then `POST /api/probe`
with `{"kinds":["claude"],"locations":[]}`, or with `"only_locations": true`
when you named the folders. The same request is sent with approval, so
revalidation stays within those choices. `GET /api/providers` gives each
tool's name, summary, folder hint, usual locations and variables. Empty
`kinds` explicitly means no tools. Legacy requests and the CLI retain full
discovery when that field is omitted.

A per-user `archive.toml` has no per-Mac file, so there `probe` only reports:
`--accept` and `POST /api/probe/accept` refuse, and the `[[sources]]` wanted are
copied into `archive.toml` by hand.

Pharos has two verbs for keeping the library current: **capture** copies
this Mac's source files into the library, and **index** makes conversations
searchable. Settings → Sources keeps the ways to add sources, source
configuration, and enable switches, with **Open Background Processing** linking to
the controls. Settings → Background Processing shows what Pharos keeps current
on its own, Frequently, Hourly and Daily, with each item's measured cost, and
offers **Index changes now** and a **Run now** on each item, including the
captures and any pending library upgrade. Progress and each running item's
**Stop** control are on that page too. The header button beside the library
chip runs **Index
changes**: it indexes what changed in this Mac's sources, without capturing
them. Settings → Background Processing also offers the schedule's controls
(on, paused, only when I ask; the interval and the daily time), measured
costs, integrity verification, and stoppable/resumable recovery. See
[Index changes](incremental-sync.md) for controls, repair modes, and API
details.
The enable switch sits in each source card's header. Below the cards, **Macs and
captures** shows when each source was captured and indexed, and what still
needs indexing. The API can still target one host or source with `POST
/api/index` using `{"host": …}` or `{"sources": […]}`. Passing
`"auto_upgrade": true` continues with pending library upgrade work after a
successful index, even if the browser closes.

### Claude Chat settings and missing model selections

**Claude Chat settings** is a separate source from Claude.ai exports. Imports
include a matching settings source if it is already enabled. Otherwise, the
import proceeds with the export alone and checks for missing model information
after indexing. You can also add this source using **Look for sources** in
Settings → Sources and enable it for automatic updates.

A manually configured source is:

```toml
[[sources]]
name = "claude-chat-settings"
kind = "claude-ai-settings"
path = "~/Library/Application Support/Claude"
account = "local"
enabled = true
```

Use the same `account` label as the Claude.ai export source to associate settings
with imported conversations. UUIDs match within that account label; organization
UUIDs remain part of each observation. Account labels do not prove two organizations
are the same, so observations from different organizations remain separate.

The enabled source participates in automatic updates, using the configured update
schedule and source selection. Every acquisition preserves only the allowed settings
projection before indexing it. Previously captured observations survive cache eviction
and can be indexed on another Mac without Claude installed.

When imported Claude Chat conversations have no recorded model or current model
selection, Pharos offers **Add missing Claude model settings** in Settings →
Sources, in an affected conversation, and after indexing an import. The prompt
shows how many imported conversations need model information for that account:

1. Open the Claude desktop app and select the **Chat** tab.
2. Click **View all** at the bottom of the **Recents** list.
3. Scroll down until you reach your oldest conversation, letting older chats
   load as you go.
4. Return to Pharos and click **Capture settings**.

That button captures the available settings and indexes them in one action, then
reports how many conversations still lack model information. It creates a paused
settings source if needed and preserves the enabled/paused state of an existing
source. No recording session or ongoing source acquisition is required. Loading
the history list makes settings available without opening each conversation.

The prompt is absent when there are no affected imported chats. Explicitly
reported assistant models and current observed model selections both resolve the
prompt. A newer unknown or conflicting selection does not inherit an older model.
Missing effort or thinking mode alone does not trigger another backfill prompt.

Only settings present in Claude’s cache can be collected. Opening a chat does not
guarantee Claude writes another supported cache entry. The current parser supports
Chromium simple HTTP cache version 5, plain JSON and Zstandard conversation-list
responses from `claude.ai/api/organizations/<uuid>/chat_conversations_v2`.
Incomplete or unsupported entries are skipped with capture warnings so valid
observations can still be saved. The source never claims complete chat-history
coverage.

Imported conversations show these selections in the session header and Library
model and effort columns, with their evidence in **Source details** and in the
conversation API’s `selected_settings` object. These are saved selections at the
response’s HTTP Date (or explicitly labelled cache-file modification time), not
proof of the settings used for each message. Missing fields stay unknown, and a
newer observation with an unknown field does not inherit an older value. For an
unreported response model, output and its API cost can be estimated using a saved
selection as an explicit assumption. The cost covers estimated output and estimated
processed input under an assumed cache division, and stays partial. This source itself does not generate token estimates.

## Running from an external drive

Pharos.app runs from Applications; a drive holds only a library folder. The app's
broker (`pharos app`) starts one service per connected library, from the app in
Applications. That service keeps the library's catalog open, so the drive is
busy while it runs. Agents' MCP servers (`pharos mcp-app`) forward to the broker
and never open the catalog themselves, so they don't keep the drive busy (see
[MCP access](#mcp-access)).

**Ejecting.**
1. **Eject in Pharos** (native menu or Background Processing panel) first saves the open UI
   session.
2. It then asks the broker to release the library's volume
   (`POST /api/app/release-volume`). The broker stops that library's service as a
   release:
   - the service refuses new requests;
   - it stops a running index between workspaces (the next index resumes it);
   - it lets requests in flight finish;
   - it closes the catalog, checkpointing its WAL, and exits.
3. macOS ejects the drive, and Pharos stays open with its other libraries.

If the release cannot finish within 7 seconds, Pharos says "The library is still
closing. Try ejecting again in a moment." The library's service still stops, so
the next attempt usually succeeds. Eject is refused while a library operation (a
transfer, restore or delivery) is running. Pharos says "Pharos is finishing a
library operation. Eject again when it is done."

Pharos also watches each library's volume, by UUID, through DiskArbitration. An
eject from Finder or `diskutil eject` asks Pharos to release the library first.
The eject is approved once the release succeeds; otherwise it is refused with
one of those messages, or "Pharos could not release the library on this
drive: …" for any other failure. Quitting Pharos stops every
library's service the same way. Agents' MCP tools then report that Pharos is
offline until it is reopened.

**Unplugging without ejecting.** The service notices within about a second that
the catalog's directory is gone, or that SQLite's memory-mapped index has
faulted. It exits with "the library's drive disappeared … Reconnect the drive to
continue", without touching the catalog again. Every commit is atomic and flushed
to the drive, so at most the workspace being indexed is lost, and the next index
indexes it again. Pharos keeps running and shows the library as disconnected.
When the same volume mounts again, even at another mount point such as
`/Volumes/euclid 1`, the broker restarts its service within a few seconds.

Older portable installs ran a copy of Pharos.app from the drive itself. Ejecting
then quit the whole app. See [migrating older portable
installs](releases-and-updates.md) to move to an Applications install.

**Stopping the service.** SIGTERM and SIGINT stop `serve` the same way as a
release, within 7 seconds (a second signal exits at once); the app sends
SIGTERM when it quits, with or without a window open. The app also starts the
service with `PHAROS_PARENT_PID` set to its own process, and the service stops
the same way within about a second once that process is gone, so a force quit
or a crash of Pharos does not leave the service holding the drive. A service
started without it (by `pharos serve` in a terminal, or a launch agent) keeps
running on its own.

**Two services on one Mac.** Cookies ignore ports, so each service names its
login cookie `pharos_token_<port>`; a per-user install on 8765 and a library on
8766 do not sign each other out.

**Manual macOS tests.** These are opt-in and are not run by any default test
tier. Run them from the repository root when changing the code they exercise.
All require macOS and Xcode Command Line Tools (`xcode-select --install`).

| Command | Coverage and when to run | Other requirements |
|---|---|---|
| `macos/test/run-light.sh` | Native menu state, preferences, reopen/index/eject actions and update preference migration, skip/dismiss behavior, Update when idle (held install, idle policy, waiting and stopping), startup shutdown/recovery, process coordination and installation leases; after changing `MenuBar.swift`, `UpdateNotice.swift`, `PharosApp.swift` or `UpdateLifecycle.swift`. | A logged-in GUI session for AppKit. Disposable child processes and stubbed HTTP; no app build, production service, disk images or release keys. Downloads pinned Sparkle if uncached. |
| `macos/test/dictation.sh` | Dictation session lifecycle (start, stop, cancel, replacement, time limit, denied microphone) with fake recorders, then a spoken file from `say` transcribed through the microphone's conversion and SpeechAnalyzer path; after changing `Dictation.swift`. | No microphone or GUI. Transcription needs macOS 26; the first run may download the speech model for the current language. |
| `macos/test/menu-bar.sh` | Just the native menu checks. | Same GUI requirement; optionally pass an output PNG path to save the menu icon. |
| `macos/test/swift-harness.sh [PORT]` | App DiskArbitration handling, service logs, release, Quit/MCP cleanup, real update leases/reconnect refusal and the Eject flow; after changing `LibraryVolume.swift`, `Launch.swift` or eject behavior. | Go, Node.js/npm, Python 3 and rsync; dependency downloads for the app build. Builds from a temporary checkout copy, then creates a 300 MB APFS image. Default port: 18768. |
| `macos/test/eject-release.sh [PORT]` | Service release during sync, forced detach, catalog integrity and sync recovery; after changing service shutdown or drive handling. | Go, Python 3, curl and sqlite3. Creates a 2 GB sparse APFS image. Default port: 18767. |

The two drive harnesses use `hdiutil` and `diskutil` on their own throwaway
images under `/Volumes/PharosTest-*`, use temporary support directories, and
never launch Pharos. Choose unused test ports (never 8765/8766). The Swift app
build installs npm dependencies and generates assets only in its temporary
copy, so it can run alongside `npm --prefix web test` in this checkout.
It uses the pinned npm packages and checked-in Go backend (`GOWORK=off`),
leaving any local Query Table links and workspace files in the checkout intact.

Legacy per-user adoption is covered by `internal/archive/adopt_test.go`,
including schema-4 fixtures and copying while the source catalog is being
written. Run `go test -run TestAdopt ./internal/archive` when changing adoption.

### Library status and Eject

While Pharos runs it has the catalog open, whatever else it is doing, so the
way to disconnect the library's drive is **Eject** at the right of the drive
panel's title (above): it releases the library, stops agents' Pharos MCP servers,
and ejects the drive. Quitting the library's app also stops its service and MCP
servers and closes the catalog (above); eject the drive in Finder afterwards
once nothing else runs from it.
Unplugging without ejecting is only "probably fine" when nothing is running:
every commit is atomic and flushed, so nothing committed is lost, but work in
progress is, and the next run redoes it.

`GET /api/library/status` says what holds or writes the library right now:

- `drive`: `name`, `mount_point`, `volume_uuid`, `location` (`external`,
  `disk-image`, `internal`, `unknown`), `mounted`, `ejectable` (under
  `/Volumes` and not the internal disk), and `pinned` (`volume_id` is set);
  also `library_dir`, `config_path`, `catalog_path`, `capture_root`, `host`,
  and `catalog_open` (always true while the service answers).
- `activities[]`: `kind`, `label`, `detail`, `progress` (0–1, or null when it
  cannot be estimated), `started_at`, optional `estimated_completion_at`, `writes` (whether it writes to the drive),
  and `on_eject` (what a release does to it). Kinds: `sync` and `index` (runs),
  `capture` (by the service), `capture-other` (another process on this Mac,
  such as `pharos capture`, holds the capture lock; Pharos cannot stop it,
  and it keeps the drive busy), `backup` (a local backup, which also writes the library's `backups.json`,
  or a cloud upload, verification or destination test, which stage files on
  the drive),
  `git` (the main-branch merge lookup that follows a sync or an index, or the
  first scan of a catalog), and `maintenance` (among others, Search view rows
  still to be indexed, listed once that has run for 15 seconds: those an
  index writes are indexed within seconds of each record).
  `stoppable` work carries the `stop_path` to POST to stop it (below), and
  `stopping` once it has been asked to.
- `library_refresh`: `stopped`, and while it is, `pending` (workspaces left
  to index). See **Stopping Search view indexing** below.
- `idle` (nothing running), `writing` (something writes to the drive), and
  `safe_to_unplug`, which equals `idle`, as does `GET /api/capture`'s field of
  that name.
- `unplug`: `action` (`eject`, or `none` for a library on the internal disk),
  `without_eject` (`probably-fine` when idle, `unsafe` otherwise,
  `not-applicable`), and a `summary` for people.

The header shows the drive's name and a status dot: green when idle, brass
and pulsing while work runs, and red and pulsing when something needs
attention (a failed or interrupted index, or an index verification mismatch;
an index that left sources to the next run because a capture was using them
is not a failure). The header
shows no other alert. The chip opens the Background Processing panel: what
needs attention, each with a button to deal with it, then each running
operation with its step ("step N of M"), measured amount, time range when one
is known, who started it and elapsed time. Stage estimates blend the live pace with past runs
of the same stage on this Mac; the whole-operation forecast predicts each
remaining step from that step's history and is withheld until every
remaining step has some. See [Progress and time estimates](progress-estimates.md).

**Stopping Search view indexing.** `POST /api/library/refresh/stop`
(reached through the Background Processing panel's **Stop**) stops
recomputing Search view rows and answers `{"stopped": true}`, or `false` if
it was already stopped. The batch in progress is abandoned, not committed, so
its workspaces stay pending with the rest. Nothing is lost: the Library works
out a pending workspace's row as it shows it, which is slower on a large
backlog. It stays stopped, and off the list of running work, until
`POST /api/library/refresh/resume`, a Capture & index
(`POST /api/library/update`), or the next start of Pharos.

In the app, the Background Processing panel's title has **⏏ Eject** at its right when the
library is on a drive that can be ejected. With nothing running it ejects at
once; otherwise it first lists the work an eject stops, with what stopping
each one does (an index resumes on its next run; a cloud upload starts over),
and asks to **Stop and eject**. It goes through the app's eject
handler (above), so it stops agents' Pharos MCP servers too; a reason Pharos
kept the library shows under the title. A plain browser cannot eject and shows
no button: quit the library's Pharos.app, which stops its service and MCP servers,
stop any other processes running from the drive, then eject it in Finder or with
`diskutil eject`. If serving directly with `pharos serve`, stop that service and
agents' MCP servers by hand before ejecting.

## Capture

Indexing parses every source into the catalog and is slow; copying the raw
source files is fast. `capture` copies this Mac's sources onto the capture root,
normally on the library drive. Once it finishes the drive can be unplugged and
the captures indexed later, on any Mac. A capture also keeps raw evidence that
the tools themselves delete (Claude Code removes transcripts after
`cleanupPeriodDays`, 30 by default): a captured file is never deleted.

```sh
pharos capture              # every enabled source of this Mac
pharos capture claude codex # just these (a named source is captured even if disabled)
```

A machine that does not run Pharos (a cloud sandbox, a CI runner) captures
and uploads with [`pharos capture-push`](capture-push.md) instead, and
**Settings → Sources → Collect from other machines** sets that up and
connects the bucket to this library.

The command prints a JSON summary, exits non-zero if anything failed, and never
opens the catalog. The service offers the same as `POST /api/capture` (optional
body `{"sources": ["claude"]}`), which starts a run in the background and
answers `202`, or `409` while a capture is running. `GET /api/capture` reports
per-source progress (files and bytes copied, snapshots, errors) and
`safe_to_unplug`, which is true when nothing at all is running, as reported by
[`GET /api/library/status`](#library-status-and-eject): no capture (by the
service, the CLI, or anything else on this Mac holding the capture lock), sync,
index, backup, Git lookup, or Search view indexing. Even then the service has
the catalog open, so eject the drive rather than pulling it.

```toml
# Default: "captures" beside library.toml in a library; otherwise
# "<catalog directory>/captures".
capture_root = "captures"
# Previous database snapshots kept besides the latest (see below).
capture_snapshot_generations = 1
# Days a transcript's source must be unchanged before its capture is stored
# compressed; 0 keeps latest transcripts uncompressed (see below).
capture_compress_after_days = 14
```

Session outcomes ([projects-and-outcomes.md](projects-and-outcomes.md)) judge
rework within a window after each session's last edit:

```toml
# Days after a session's last edit in which a later session's edits to the
# same files count as rework. Changing it judges every session again.
outcome_rework_days = 14
```

Outside a library the default is beside the catalog rather than under
`archive_root`, because that drive may be absent. For the same reason the parent
of `capture_root` must already exist: a missing mount point under `/Volumes` is
never recreated on the startup disk.

**Layout.** Captures are kept per Mac (the host ID of `GET /api/sources`) and per
source:

```text
captures/<host-id>/
  host.json                 # id, label, user, first/last capture
  .capture.lock             # held (flock) by a running capture
  <source>/
    manifest.json
    files/...               # latest capture, mirroring the source's layout
    history/<stamp>/...     # superseded versions, named by their captured_at
```

**Index changes uses live inputs by default.** Experimental filesystem capture
requires `retained_input_capture = true`; SQLite row export and logical
acquisition require `sqlite_record_capture = true`. Neither is enabled by an
upgrade. The filesystem option retains unbounded immutable revisions and is
not suitable for production timers yet. See the [source rollout
matrix](incremental-sync.md#source-acquisition-rollout). Explicit Capture keeps
its normal native snapshots, and Index captured files uses temporary readers
without retaining additional inventories unless acquisition was opted in.
Metadata backfills during sync and upgrades read existing captures or local
files without creating additional transcript copies. Editing a source's path
or account does not require a new capture source name; immutable inventories
retain their original acquisition configuration.
The catalog remains part of local/cloud backups; encryption, schedules and
upload permissions keep their existing behavior.

**What is captured** is exactly what the source's adapter reads:

| Kind | Captured |
| --- | --- |
| `claude` | every `*.jsonl` under the path, including `<session>/subagents/**`, and project `sessions-index.json` title metadata |
| `codex` | `*.jsonl` and `*.jsonl.zst` under `sessions/` and `archived_sessions/`, `rollout*` files, `session_index.jsonl` names, and snapshots of state databases with `threads.name`. Codex compresses a rollout idle for a week to `.jsonl.zst` and deletes the plain file; capture copies the compressed file as it is, and while both forms exist only the one the index reads: the newer, or the plain one when they are as new. A compressed rollout keeps the plain file's identity (its path, the size its frame declares, and its mtime), so compression alone re-parses nothing |
| `antigravity` | each conversation's `brain/<id>/.system_generated/logs/transcript_full.jsonl` (or `transcript.jsonl` when that is all there is), `annotations/*.pbtxt` titles, and snapshots of `conversation_summaries.db` and of each conversation's `conversations/<id>.db` (its model requests and token usage) |
| `conductor` | a snapshot of each SQLite database that has session and message tables (not, for example, `cache.db`) |
| `tl1` | the registry, then for each installation the adapter reads a snapshot of its database (`files/installations/<id>/`), its `transcripts/**/*.jsonl`, and procedural attempts' script logs (`<attempt>-script.log`, `-script.stderr.log`, `-script.stdout.log`) |
| `canonical`, `tl1-export` | the export file, or the directory's `*.json` |
| `chatgpt`, `chatgpt-export` | A selected ZIP, or managed hashed ZIP snapshots and their receipt; folder inputs retain producer-declared evidence (or recognized conversation/sidecar/media files for legacy folders), excluding account records. Conversation shards take precedence over `conversations.json`. |
| `claude-ai` | a chosen ZIP or conversations file, a folder's top-level conversations files (never its other ZIPs), or every verified part and the credential-free inventories of a managed export collection, whole |
| `claude-ai-settings` | filtered, immutable JSON projections of supported Claude Desktop HTTP conversation-list cache entries; original cache files are never copied |
| `copilot` | each session's `events.jsonl` and `workspace.yaml` under `session-state` (or an older release's flat `<id>.jsonl`); not `session-store.db`, Copilot's own index, nor its config, logs or file snapshots |
| `opencode` | a snapshot of each `opencode*.db` holding only its session, message, part and project tables: OpenCode keeps credentials, accounts and settings in the same database, so a snapshot is a copy of those tables, row by row, and nothing else is ever written to the capture, even by one that stops part way. With `sqlite_record_capture`, the rows copied before indexing leave out the same tables. A session deleted in OpenCode before its last capture was indexed is indexed from an older snapshot that holds it |
| `openclaw` | selective snapshots of native session and transcript tables, including embedded compressed payloads and canonical reset/deletion archive blobs before file publication; referenced cold archives and, for legacy JSONL, `sessions.json`. Authentication, configuration, workspace files and memory indexes are excluded |
| `hermes` | selective snapshots of `sessions`, `messages` and `session_model_usage`, including each named profile. Authentication, configuration, memory, trajectories and unrelated runtime tables are excluded |
| `cline` | each session's `<id>.json` and `<id>.messages.json` under `sessions`; not its compacted context (`<id>.compaction.json`), nor Cline's settings (which hold provider credentials), index database or checkpoints |
| `vscode-copilot` | each chat session's file under `workspaceStorage/<hash>/chatSessions` or `globalStorage/emptyWindowChatSessions`, and its window's `workspace.json`; not a session's older `.json` beside its journal, nor the rest of the user folder: settings, `state.vscdb` databases and extension storage, which can hold other extensions' secrets |
| `cursor` | a snapshot of `globalStorage/state.vscdb` and of each window's `state.vscdb`, and each window's `workspace.json`. A snapshot is a copy, row by row, of only the composers, their messages and headers, and a window's list of its composers, with each composer's encryption keys and encrypted state left out: Cursor's sign-in tokens (`cursorAuth/*`), settings and every other row are never written to the capture, even by one that stops part way. No rows are copied before indexing, even with `sqlite_record_capture`, since only a snapshot leaves them out; rows that option exports come from the snapshot. A composer deleted in Cursor before its last capture was indexed is indexed from an older snapshot that holds it |
| `cursor-cli` | a snapshot of each chat's `store.db` under `chats`, and its `meta.json`. A snapshot is a copy, row by row, of the chat's blobs and of only the metadata Pharos reads (its ID, latest root, name, start, mode and model), so never its encryption key (`blobEncryptionKey`); nothing else is ever written to the capture, even by one that stops part way, and no rows are copied before indexing. Not the rest of `~/.cursor`: the CLI's sign-in (`cli-config.json`), settings, projects and extensions. A chat deleted before its last capture was indexed is indexed from the capture that holds it |
| `zed` | a snapshot of `threads/threads.db` holding only its `threads` table, copied row by row, so tables a later release adds are left out; not the rest of Zed's data folder: its settings, extensions and other databases. With `sqlite_record_capture`, rows are also exported from the threads table before indexing. A thread deleted in Zed before its last capture was indexed is indexed from an older snapshot, with the rest of its group |

**Incremental and interruption-safe.** A file whose size and mtime match the
manifest, and whose captured copy is still intact, is skipped. Anything else is
copied to a temporary name beside its destination, fsynced, and renamed into
place; the copy keeps the source's mtime. The manifest is replaced atomically
after a full device flush (`F_FULLFSYNC`), which also makes every file copied
before it durable, and is checkpointed every few seconds. A run stopped at any
point (error, kill, unplugged drive) leaves the previous captures and manifest
valid; the next run removes half-written temporaries, copies again anything the
manifest does not vouch for, and continues. Only one capture per Mac runs at a
time. JSON Lines logs are copied whole when they change: this Mac's sources
change by about 100 MB an hour, so copying only appended tails was not worth its
complexity. A file whose new content does not begin with the previously captured
bytes (a rewrite rather than an append) has its previous capture moved to
`history/` first. A source file that disappears keeps its capture and is marked
`missing_since`. A source whose path is missing altogether is reported as failed
and nothing is marked missing, because an unmounted or moved location is more
likely than a deletion.

**Databases** are never copied raw (a live database, `-wal`, and `-shm` copied
separately can be inconsistent). Each is snapshotted with SQLite's online backup
API from a read-only, query-only connection. Every step of the copy reads from
one read transaction held throughout, so the snapshot is consistent while the
app keeps committing (in WAL mode the app is not blocked), and the copy can stop
between steps of 16 MB when the service is released. The snapshot is converted to a
self-contained rollback-journal file. A database whose file and WAL sizes and
mtimes are unchanged is not snapshotted again. A session deleted from a database
disappears from its next snapshot, so the previous snapshot is kept as a
generation in `history/`; `capture_snapshot_generations` sets how many (default
1, i.e. latest plus previous: about 17.5 GB for an 8.7 GB Conductor database).
Verified logical [SQLite records](sqlite-records.md) retain exported evidence
beyond native rotation; files without verified export/closure remain protected.
Unexported or legacy sessions still depend on the catalog and surviving native
generations. Historical backfill and the real-library validation remain separate
milestones. The previous generation gives indexing a full capture cycle to pick
up a session deleted at the source, and where captures are indexed, a snapshot the index has
not yet seen is kept longer (see [Indexing captures](#indexing-captures)). Raise
it where the drive allows.

Once the index has read a generation, the service stores it zstd-compressed
under the same name, in the background every 15 minutes (about 9.5× smaller
for Conductor; see [capture compression](capture-compression.md)). A pinned
generation, one a history backfill has paused, and an unverified SQLite-record
generation are left as they are. Readers that open a compressed generation
(salvage during an index, a forced reindex, record exports, history backfill,
verification) decode it into a temporary reader directory first, which needs
its original size free on the drive. Each Mac compresses only its own
captures. A capture with a compressed generation has manifest version 6, which
builds before this change refuse rather than misread.

The same pass compresses earlier versions of captured files, which are kept in
`history/` and never parsed again, and cold latest transcripts: Claude
transcripts, Codex rollouts and Antigravity transcripts whose source has not
changed for `capture_compress_after_days` (default 14; 0 turns this off), that
the last capture found unchanged, and whose current version the catalog has
indexed (Claude JSONL about 3×, Codex rollouts about 2.2×). Index files every
index reads (`sessions-index.json`, `session_index.jsonl`), run logs,
annotations and TL1 transcripts, which TL1's index parses whenever its
database changes, stay uncompressed, as do the latest files of sources with
retained-input capture, whose durable revisions keep the original anyway. An
index reads a compressed transcript only when it parses it, decoding it as it
reads; a normal index over unchanged files decodes nothing. A transcript that
changes again is captured in full and uncompressed, and its compressed copy
moves to `history/` if it was rewritten.

Latest database snapshots are compressed the same way once idle: their source
database has not changed for `capture_compress_after_days`, the last capture
found them unchanged, and the index has read them. A database the source's
index opens on every run stays uncompressed: Conductor's, Codex's naming
databases, Antigravity's summaries and TL1's installation databases. In
practice that leaves Antigravity's per-conversation request databases, which
an index reads only to parse their conversation, decoding them into its
temporary reader directory. A database that changes again is captured afresh,
uncompressed.

**Low impact.** The capture's disk I/O runs in the utility I/O tier on its own
thread, yielding to interactive work without the background tier's long stalls,
while the service's other requests keep their priority. Copies stream through
four 1 MiB buffers, so memory stays bounded whatever the file size. SHA-256 is
computed while copying, on a separate goroutine.

**Manifest** (`version` 1; paths in `captured` fields are slash-separated and
relative to the source's capture directory):

- `host`, `source` (`name`, `kind`, original `path`, `account`), `updated_at`.
- `files[]`: `path` (original, absolute), `captured`, `size`, `mtime`,
  `mtime_ns` (the source's, also set on the captured copy), `sha256`,
  `captured_at` (changes whenever the file is captured again), `missing_since`,
  and `previous[]` versions kept in `history/`.
- `snapshots[]`: `path`, `captured`, `size`, `captured_mtime_ns`,
  `captured_at`, `method` (`sqlite-backup`), `source` (database and WAL size
  and mtime it was taken from), `missing_since`, and `generations[]` (each with
the `source` state it was taken from, when recorded).
- `installations[]` (TL1): each registry entry's original `db_path` and
  `transcripts_dir` with their captures, and its `code_repo` and
  `config_path`, which are not captured; `path_map[]`: every original path
  (source root, databases, transcript directories) and its capture. Entries that
  left the source are kept.
- `last_run`: start and finish (no `finished_at` means the run was interrupted),
  counts of files and bytes copied, unchanged, missing, snapshots, `errors`,
  and `warnings`.

Besides the manifest, a source's directory may hold `indexed.json`, written only
by the index (below).

## Indexing captures

`index` parses captures into the catalog on any Mac that has the library,
whether or not the Mac that captured them is attached. It never reads the
original source paths.

```sh
pharos index                        # this Mac's captures
pharos index --host host_… claude   # another Mac's, just its claude source
pharos index --all-hosts            # every captured Mac
```

The command prints a JSON summary (per source: `host`, `source`, `workspaces`,
`conversations`, `messages` written, `parsed` and `unchanged` parts, `older`
records passed over, `error`) and exits non-zero if a source failed. One index
of a capture runs at a time, whether started by the CLI or the service (a flock
on the source's `.index.lock`); a second one fails at once. The service offers `POST /api/index` with
`{}` (this Mac), `{"host": "host_…"}` or `{"all_hosts": true}`, each optionally
with `"sources": ["claude"]`. It starts a run in the background and answers
`202` with it; `400` for a host or source without captures, `409` while a sync or
another index runs (they share one lock), `503` if the capture root is
unavailable. `GET /api/index` returns `active`, `run` (the latest) and `runs`,
shaped like sync runs (`kind` `capture-index`, `sources` labelled
`<host-id>/<source>`, per-source `results`, running totals). Before it parses
anything, a run has phase `counting` while it counts, without parsing, the
conversations (a session with its subagents) that changed since they were last
indexed; `total_conversations` is that count and `done_conversations` how many
the run has handled. `progress` (0 to 1, `null` while counting or with nothing
to measure) is what the progress bar shows: conversations handled, with each
source that cannot be counted (a whole-file kind such as TL1, ChatGPT, Claude.ai or a
canonical export, or a capture that will not open) as one step of its own, so
it does not take the count from the others. `hosts` follows: each
captured host's `id`, `label`, `user`, `current` (this Mac), and `sources[]` with
`kind`, `captured_at`, `capture_finished`, `indexed_at`, `coverage`, `error` and
`needs_index`. A release (before an eject) stops an index between records, and
the next run resumes it.

**Stopping an index.** `POST /api/index/cancel` stops the running index, or the
running Index changes (they share one lock), and answers `{"stopped": true}`, or
`false` when nothing was running. In the app, Settings → Background
Processing's **Stop** beside a running index, and the **Stop** in the
Background Processing panel's title (which stops everything running), stop it
the same way through `POST /api/operations/stop`. It stops the same way a
release does, between records: the record being written finishes and commits, so
everything already indexed stays. Unlike a release, the service carries on, so
what the run did write is still linked across Macs, checkpointed and looked up
in Git, and the run ends `interrupted` with `stop_requested` true. The app shows
that as stopped, not failed, unless the run also hit a real error (another
source failing, or the linking step), which it still reports. Sources not yet
reached, and the one stopped, still show `needs_index`; the next index skips
every record already written (they show as unchanged) and parses only what is
left. A stop that arrives after the last source has been handled, while the run
links, checkpoints and rebuilds, changes nothing: the run completes normally. A
capture cannot be stopped this way. The service also accepts `"only_needed":
true` to limit a run to sources with new captured data, an incomplete prior
index, snapshots awaiting an index, or a new indexer version; the Settings
action uses this. A capture that copied no new data stays marked indexed. Within a selected
source, unchanged transcript files and Conductor sessions are skipped. An
indexer version change rechecks their parts. Run results distinguish
conversations written, parts parsed, unchanged parts skipped, and whole
sources already current. A running index, and the Git lookup that follows one
that wrote records, make `safe_to_unplug` false. An index records the
capturing Mac's source state only when it completes: a capture failing to
index, perhaps
on another Mac, leaves that Mac's own sync state as it was. In the app,
onboarding offers **Index now** after its capture, and Settings → Background
Processing indexes captured files from every Mac (see [Adding a Mac](#adding-a-mac)).

**Attribution.** Everything an index writes belongs to the Mac that captured the
data (the capture directory's host ID), not the Mac running it: the source's sync
state (the same row a live sync of that source on that Mac writes), per-record
and per-part state, sightings, and each conversation's writer. Origins and
evidence locators name the original source paths, never the capture's (for
Conductor `sqlite:<original database path>`). A live sync and an index of the same
Mac's data therefore agree on each conversation's writer, so neither pays the
check that another copy holds every stored message, and they share per-part
state, so data one has parsed the other passes over. A capture from another Mac
is never matched against this Mac's Git checkouts, since the same path here may
be an unrelated checkout; its repositories are named from recorded remotes and
paths only. What such an index parsed is marked as parsed elsewhere (its
fingerprint and part states), so the capturing Mac's own next sync parses it
again and fills in what only its checkouts know.

**An index never rolls anything back.** Every write records the version of the
source it was read from, per workspace and per conversation copy, on the
capturing Mac's clock (`copy_versions`): a transcript's mtime (captures keep
it), or a database's last commit from its and its WAL's mtimes (read after the
read transaction began when live; from the manifest, taken before the snapshot,
for a capture). A capture's conversation older than what its Mac already wrote
is left alone; the workspace's own fields, work items, changes and pull
requests are replaced, and messages pruned, only by a capture no older in any
part, exactly as a live sync would. A record with nothing newer is counted as
`older` and nothing of it is written. This holds whatever the source's sync
state (failed, interrupted, never run), with or without part states, after a
parser change, and for a renamed source. Rows written before versions were
recorded compare against when their sighting was last written, which is no
earlier than the read they came from. A live sync is authoritative as before:
if it read the source before a capture that was indexed while it ran, its
write stands until the next sync. TL1's analysis tables (tl1_*), which are
replaced per installation, follow the same rule: a capture's database snapshot
older than the one they were read from leaves them as they are, and they
record the Mac the installation is on with its original paths there.

**Finding the captured bytes of a locator.** `conversation_sightings` gives the
`host_id`, `source_name` and `origin` of each copy of a conversation. In
`<capture_root>/<host_id>/<source_name>/manifest.json`, the `files[]` entry whose
`path` is the origin is a transcript's capture; otherwise the longest `path_map[]`
`original` prefix of the origin maps it (database snapshots, TL1 transcript
directories). An evidence locator is the origin followed by `:<line>` (Claude
blocks add `:block:<n>`), or `sqlite:<database>:<table>:<session>:<column>:<n>`.

**Only what changed is parsed**, by `index` and by live syncs alike. A source whose
whole-tree fingerprint is unchanged is skipped as before. Otherwise a Codex
transcript, or a Claude session together with its `subagents/` files, is parsed
only if one of its files' size or mtime differs from what that Mac last indexed
(`source_item_states`), and a new subagent file re-parses its session. A
Conductor session is parsed only if its session, workspace or repository row, or
its messages' count, highest rowid, or latest send or cancellation time changed.
Conductor's own indexes answer those without reading any message: about 7 s for
a freshly captured 8.7 GB database with 1.7 million messages, against 7 minutes
to parse every session (15 with the Git lookups a live sync makes). The
per-record digest still decides whether anything is written, and a capture
older than what that Mac already indexed is not even parsed where its part state
says so. Canonical, ChatGPT, Claude.ai and TL1 sources are still parsed whole when their
fingerprint changes. Part and copy versions raised the catalog schema version to
6: a build without them would sync around that state, so older builds refuse
the catalog. The tool ledger, message senders, human authorship, the TL1
analysis tables, and timestamps stored in one sortable format raised it to 7,
for the same reason: a version-6 build would re-ingest conversations without
rebuilding their tool ledger, record TL1 sources as synced without their
analysis, and write timestamps in the old format.

**Captures keep going during an index.** An index briefly takes the host capture
lock to lease its inventory, then releases it before planning and parsing. A
long index never holds up a capture or "safe to unplug". Captured files are
replaced by rename, so the index reads the version it opened whole and records
that version's size and mtime (not the manifest's); a file replaced meanwhile is
parsed again next time. A manifest naming a captured path that is not under the
source's `files/` or `history/` is refused by both capture and index.

**Superseded database snapshots.** A Conductor session deleted at the source
survives only in older snapshots. After indexing the latest snapshot, the index
takes from each superseded snapshot it has not seen the sessions that no newer
snapshot holds, then lists the snapshots it no longer needs in the source's
`indexed.json` (`{"version": 1, "snapshots": [{"path", "captured_at"}]}`),
except for a database whose snapshots a capture replaced while it was indexed,
since what was read is then unknown.
Once that file exists, capture keeps an unlisted snapshot past
`capture_snapshot_generations`, up to as many again (at most `2 × generations`
previous snapshots per database), and past that prunes the oldest with a warning
in `last_run.warnings`, so an index that never runs cannot fill the drive. With
no `indexed.json` (captures never indexed) retention is as described above.
Superseded TL1 snapshots are listed without that pass: the TL1 adapter cannot
index only what is missing.

**Limits.** A Conductor message edited in place while its session row, count,
highest rowid and send and cancellation times all stay the same is not seen
until the session next changes (Conductor updates the session row as its status
changes). Git lookups (a commit's files, main-branch merges) are not part of a
Conductor session's change signal; main-branch merges are refreshed after every
sync and index anyway. A transcript rewritten rather than appended to is indexed
in its latest version only; earlier versions stay in `history/`.

## Keeping the library safe

The library drive holds every archived conversation, including any secrets
pasted into them, and it may be the only copy. `pharos doctor` and
`GET /api/health` (under `drive`) check the drive holding the library, or for a
per-user `archive.toml` the drive holding `archive_root`, and say what to do
about each problem. Pharos never runs the commands it recommends: they need an
administrator password or change the drive, so they are yours to run.

| Check | Reported when | What to do |
| --- | --- | --- |
| `encryption` | the volume is not encrypted; on the internal disk, FileVault is off (Apple silicon encrypts it anyway, but it unlocks without a password); on a disk image, neither the volume nor the image is encrypted | In Finder, Control-click the drive in the sidebar and choose **Encrypt "euclid"…**, or run `diskutil apfs encryptVolume /Volumes/euclid -user disk`, which asks for a new password. Either encrypts in place and in the background; the drive stays usable meanwhile. Keep the password in a password manager: without it the library cannot be read on any Mac. For the internal disk: System Settings → Privacy & Security → FileVault, or `sudo fdesetup enable`. |
| `spotlight` | Spotlight indexes the drive | `sudo mdutil -i off /Volumes/euclid`, or System Settings → Spotlight → Search Privacy… (Spotlight Privacy… on older macOS) → + → the drive. On the internal disk, add the library's folder to that list instead (doctor cannot see folder exclusions, so it reports this as `info`); a folder named `*.noindex` is skipped too. |
| `filesystem` | the volume is not APFS | HFS+: after a backup, Disk Utility → Edit → Convert to APFS…, which keeps the data. exFAT or FAT cannot be encrypted and has no journal: move the library to an APFS volume (reformatting erases the drive). Network volumes are not safe for SQLite. |
| `location` | (`info`) the library is on the internal disk or on a disk image | |
| `free_space` | less than 1 GB is free (captures stop), less is free than the library already uses, or, at the growth rate seen across recorded backups, the drive fills within 90 days (30: `problem`) | Free up space or move to a larger drive. |
| `volume_pin` | `library.toml` has no `volume_id`, or pins another volume | Set `volume_id` to what `pharos volume-id DIR` prints. |
| `backup` | no backup is recorded, or the last is more than 7 days old | `pharos backup DEST`, below. |

Each check has an `id`, a `status` (`ok`, `info`, `unknown`, `warning` or
`problem`), a `summary` and, where there is something to do, a
`recommendation`, a `command` and an `action` (the Finder or System Settings
route). The report's `status` is the worst of them; it also has the volume's
facts (`mount_point`, `filesystem`, `location`, `encryption`, `spotlight`,
`physical_disk`, ...), the library's `sizes` on that volume (catalog including
its WAL, captures, preserved), `free_bytes`, and `last_backup`.

`GET /api/health/drive` returns just this report, from the same cache, without
the catalog-wide counts of `/api/health`, so it is cheap to poll. Settings →
Library health shows it under **Library drive**: each check's status, summary,
recommendation, and Finder or System Settings route, and its command with a
**Copy** button. Pharos still runs none of them.

To learn this, Pharos runs only read-only commands: `diskutil info -plist` and
`mdutil -s` on the volume's mount point, and `hdiutil info -plist` for a disk
image. Health is polled, so it answers from a cache of these (and of the
library's size) that is refreshed in the background every 5 minutes, or when the
directory moves to another volume; until the first check finishes it reports
`"status": "checking"`. The volume identity that `storage` and the pin check
use is cached for a minute and looked up with one `diskutil` call limited to 2
seconds; only the first poll waits for it, later ones get the cached value while
a refresh runs in the background, so a hung `diskutil` holds up neither polls
nor a release. `doctor` checks afresh, never opens the catalog, and also
reports `library_guard`: it runs even when the guards refuse to open the library,
for example while its drive is not mounted.

Why Spotlight: current macOS does not index the contents of JSON or JSON Lines
files, but Spotlight indexes file names (session IDs, project paths) and any
plain-text or Markdown files, keeps its index on the drive, where any Mac it is
plugged into can search it, and its indexer can keep files open when you eject
the drive and competes with captures for I/O.

### Backups

```sh
pharos backup "/Volumes/Other Drive/Pharos Backup"
pharos backup --prune "/Volumes/Other Drive/Pharos Backup"
```

A backup mirrors the library into a folder on another drive:

```text
DEST/
  pharos-backup.json        # which library, from which Mac, when, whether the run finished, what was missing
  library.toml
  catalog/catalog.sqlite3   # a consistent snapshot
  captures/  hosts/  preserved/
```

(For a per-user `archive.toml`: `archive.toml`, `catalog.sqlite3`, `captures/`,
and `archive_root` as `preserved/`.) Each part keeps its place relative to the
library, unless that place would overlap another part (for example an
`archive_root` that is the catalog's own directory), in which case it gets its
own name (`preserved/`). Whatever the layout, no part copies the live catalog or
its `-wal`/`-shm`/`-journal` files (the snapshot is the copy), `backups.json`,
staging, or another part. Staging is not backed up. A symlinked `archive_root`,
`captures/`, `hosts/` or host directory is backed up as the directory it points
to; symbolic links inside them are not followed (the run warns how many there
were).

- **Where.** DEST must be an absolute path (the command line resolves a relative
  one against the working directory) to a new or empty folder (hidden files
  such as `.DS_Store` aside) or an earlier backup of the same library; its
  parent must exist, so a missing mount point is never created on the startup
  disk. A folder on the library's volume, on another volume of the same
  physical drive (such as another APFS volume in its container), or on a disk
  image whose file is stored on either, is refused, and so is any folder on the
  drive holding the image file of a library that is itself on a disk image: it
  would be lost with the drive. For a per-user `archive.toml` this applies to
  the catalog's drive and `archive_root`'s alike, so DEST is on a third drive.
  One backup at a time writes to a DEST. The backup holds every conversation,
  so it warns when DEST's volume is not encrypted or is indexed by Spotlight; a
  folder on a Mac with FileVault on, excluded from Spotlight, or another
  encrypted drive is a good place.
- **One library per DEST.** The first backup gives the library a random
  `library_id`, kept in its `backups.json`, and `pharos-backup.json` records it.
  A DEST holding another library's backup is refused, so two libraries never
  overwrite or prune each other's backups. A portable library keeps its id on
  every Mac. A per-user install's identity also includes the Mac's host ID: two
  Macs' installs with the same catalog path, even with a `backups.json` copied
  by Migration Assistant, are different libraries.
- **Consistent.** The catalog is copied with SQLite's online backup API from its
  own read-only connection (as a capture snapshots databases), so a backup runs
  while the service does, never needs the catalog to be writable, and does not
  block its writes. Each host's captures are copied while holding that host's
  capture lock shared, so a capture never changes them mid-copy; a backup that
  finds a capture running waits for it ("waiting for a capture to finish"), and
  a capture started meanwhile reports that one is already running.
- **The catalog's WAL is bounded.** The snapshot holds one read transaction for
  its whole copy, and until it ends no checkpoint can reuse the catalog's WAL,
  so whatever a sync writes meanwhile accumulates there. If the WAL grows by
  more than 1 GiB during the copy, the backup stops with "the catalog's WAL grew
  … back up again once it finishes"; `catalog_wal_peak_bytes` reports how large
  it got. Measured with a 1.57 GB catalog on the internal SSD and a writer
  committing 64 KB rows with full fsync (4 MB/s, about what a large sync writes)
  the whole time: the backup took 38 s, the WAL peaked at 174 MB, and 2 s after
  the backup the writer's next checkpoint had returned it to the 64 MB journal
  size limit. At that rate the 1 GiB bound allows a copy of about four minutes,
  enough for a catalog of tens of gigabytes; back up while no large sync runs.
- **Incremental and interruption-safe.** A file whose size and mtime match its
  copy in DEST is skipped. File systems that store mtimes coarsely (exFAT to
  10 ms, HFS+ to 1 s, FAT to 2 s) match within 2 s, so backups to them stay
  incremental. Anything else is copied to a temporary name, fsynced, given the
  source's mtime, and renamed into place. The catalog is copied again only when
  its file or WAL changed. `pharos-backup.json` says `"complete": false` from
  the start of a run until the end, when it is replaced after a full device
  flush that also makes every file copied before it durable. An interrupted
  backup leaves each file either as it was or complete, and the next run
  carries on.
- **Nothing is deleted** from DEST unless `--prune` is given, which deletes files
  under `captures/`, `hosts/` and `preserved/` that the library no longer has
  (and temporaries of interrupted runs). A file is kept if it is one the run
  just copied or checked (matched by device and inode, not by name, because
  HFS+ and exFAT store accented and Korean names decomposed) or if the library
  still has a file at the name DEST lists it under; macOS's `._` files beside
  kept files on exFAT are kept too. An entry in DEST whose identity cannot be
  read is kept, a folder with everything in it, and a part with a file the run
  accounts for but could not identify is not pruned at all (with a warning).
  Where the platform reports no file identities, hard-linked files are copied
  separately and nothing is pruned. A part that could not be read completely,
  whose source is missing, or that lists no files at all is never pruned (the
  last is reported as a warning); nor is anything where the library now has a
  symbolic link.
- **Partial backups.** A part that is missing (`archive_root` whose drive is
  not mounted, or any part the previous backup had) keeps its earlier copy, and
  the run ends `"state": "partial"` with the parts in `missing`; the command
  exits non-zero, and the `backup` check warns until a full backup runs.
- **Credentials.** `github_token` and `tl1_token`, credentials for other
  services, are left out of the backed-up configuration (replaced by a comment);
  set them again after restoring. `api_token` is kept: it only guards the local
  service, whose data the backup holds anyway, and keeping it lets a restored
  library open as it was.
- **Low impact.** Like a capture, a backup's disk I/O runs in the utility I/O
  tier.
- **Recorded.** Each finished backup is added to `backups.json` beside
  `library.toml` (beside the catalog for a per-user install), under a lock
  (`.backups.json.lock`) and replaced atomically, so concurrent backups never
  lose each other's records; the catalog is not touched. The `backup` check and
  the growth estimate (full backups only) read it.

The command prints the run as JSON (files and bytes copied and unchanged,
duration, throughput, errors, warnings, missing parts) and exits non-zero
unless it completed. The service offers the same: `POST /api/backup` with
`{"destination": "/absolute/path", "prune": false}` checks the destination
(`400` with the reason if it is refused, `409` while a backup is running) and
answers `202`; `GET /api/backup` reports `active`, the latest `run` with its
`phase` and progress, recent `runs`, `last_success`, `locations`, and
`suggested_destination` (for a library on another drive with no location yet,
`~/Pharos Backup` on this Mac; otherwise empty); `POST /api/backup/cancel` stops
it. `POST /api/backup/locations/remove` with `{"path": "/absolute/path"}` removes
a location and leaves its backup in place.

**Several locations.** A library can be backed up to any number of folders,
usually on different drives. Each holds its own full backup. A folder joins the
list when a backup to it starts, from Settings, `POST /api/backup` or
`pharos backup`; the list is kept in `backups.json` under
`locations`. A library from before the list has one location, its last backup's
destination. A folder inside another location, or containing one, is refused.
Registration checks this under the shared history lock, so concurrent commands
cannot register overlapping folders. If registration fails, the backup does
not start; a previously prepared job also rechecks overlap before writing.
A running backup reserves its folder through copying and pruning, even if its
location is removed meanwhile. Overlapping folders stay blocked until it
finishes. Reservations use file locks; after a crash, the next registration or
backup reclaims stale reservations automatically.

A scheduled backup and **Run now** go through the locations one at a time, the
one that has waited longest first. Only locations that already hold this
library's backup are used, so a same-named folder on some other drive is never
written to unasked. A drive that is away waits without counting as a failure and
is due as soon as it returns. One location's failure does not stop the others,
and a retry skips the locations that are already up to date. Stopping the backup
ends the whole pass.

Failures and stopped attempts are kept per location in `backups.json` under
`unfinished_runs`, so restarting Pharos or backing up elsewhere does not lose
them. A successful backup to that location, including from the command line,
or removing it clears its earlier outcome. Removed locations are also skipped
if another location is being backed up in the same pass. A location whose first
backup was interrupted remains due after the retry wait. Each location shows
any missing sources from its last partial backup, even after another succeeds
or Pharos restarts.
Late outcomes from a removed location, or from its earlier registration if the
folder was added again, are ignored. Delayed outcome writes cannot replace a
newer saved outcome. Retained history stays newest first, including the last
records of locations that have been away for a long time.

Settings → Backups does the same: it lists each location with its last backup
and whether its drive is connected, with **Back up now** and **Remove** on each
and **Back up all connected** when more than one is. A field adds a location and
backs up to it. The panel also shows the running
backup's phase and progress with **Cancel backup**, and the result, with its
warnings (such as an unencrypted destination). A refused destination, such as
one on the library's own drive, is shown with the reason under the field. A release before an eject also stops it, within a
catalog step or a file chunk; the catalog snapshot in progress is discarded.

Measured on a synthetic 4.6 GB library (1.5 GB catalog, 4,100 files) on a
sparse disk image, backing up to the internal SSD of a heavily loaded Mac
Studio: a first backup took 12–52 s (90–390 MB/s, depending on other I/O), a
backup with nothing changed 0.07 s, and one after 50 files and the catalog
changed 4.4 s, most of it copying the catalog again. A library's catalog of tens
of gigabytes is therefore copied in minutes whenever it has changed.

**Restoring.** In Pharos, choose **Restore a backup**, select the completed
backup and a new candidate folder. The CLI equivalent is:

```sh
pharos library-recover --backup /path/Backup --to /path/NewCandidate
```

Recovery verifies the retained evidence and catalog, pins the destination
volume, and creates fresh library and writable-instance identities. The backup
stays intact. Open the resulting candidate in Pharos and review its paused
source and backup schedules before resuming them. Re-enter tokens if needed.
Changing `volume_id` or deleting `pharos-library.json` is not a restore procedure:
the directory-copy guard intentionally refuses those copies. See
[Verified transfer and recovery](library-management.md#verified-transfer-and-recovery).

## MCP access

Settings → MCP shows the local stdio command and configuration to copy into an
agent client's MCP settings. **Managed Pharos.app installations now require the
app to remain open, with the library agents should search open in it.**
Closing the window is fine; quitting the application makes its MCP tools report
that Pharos is offline. Existing bundled `mcp` registrations follow this rule
once their library is registered with the app. Reopening the app resumes the
last selected library; browsing a different library does not change MCP's
assignment. The current managed registration uses `mcp-app --application APP`.
See [MCP and the primary connection](library-management.md#mcp-and-the-primary-connection).

With Pharos in Applications, the registration is:

```json
{"mcpServers": {"pharos": {"command": "/Applications/Pharos.app/Contents/MacOS/pharos", "args": ["mcp-app", "--application", "/Applications/Pharos.app"]}}}
```

In Claude Code:

```sh
claude mcp add pharos -s user -- /Applications/Pharos.app/Contents/MacOS/pharos mcp-app --application /Applications/Pharos.app
```

Updating the app in place keeps that path. The server forwards to the running
app. Agents can read a library only while it is the library open in Pharos. After an app update, reconnect Pharos in each
agent (in Claude Code, `/mcp`).

For an explicitly standalone, unbundled CLI install the command remains the
configured `executable` with `--config PATH mcp`. Older portable installations
registered the drive's own copy, `/Volumes/<drive>/Pharos/Pharos.app/Contents/MacOS/pharos mcp`.
Re-register those with the command above. An outdated drive copy refuses newer
catalogs. MCP is enabled by default for existing installations;
the Settings → MCP switch stores its state in the catalog so it takes effect for both
new and already running MCP processes. Enabling access does not start a network
listener or configure an agent client automatically. After enabling it,
reconnect a client that previously saw an empty tool list. Settings → MCP also offers a
`search-prior-coding-sessions` skill to save in Claude Code or Codex: it walks
an agent through the conversation search tools and has it ask the user to turn
on and reconnect Pharos when the tools are unavailable.

Analyze → Dashboards → Pharos MCP charts requests served by Pharos, including
call volume, failures, estimated output size, truncation, and duration. Choose
a breakdown and compare groups or follow them over time. Open the grouped
query or matching records with the selected filters preserved. Analyze → Query
→ MCP calls provides the full query editor, optional search, saved analyses,
and sanitized call details. The latest 5,000 calls are retained; output tokens
are estimates from response size, and no response text is stored. Both Analyze
views link to Settings → MCP. Older `/mcp` links open the dashboard, or the
query when they include saved query state.

### Auditing messages and archive coverage

For saved agent thinking, use `search_text` with `surface: "reasoning"` and
quoted phrases or Boolean alternatives, for example
`{"surface":"reasoning","query":"\"Now I understand\" OR \"Now I see\""}`.
The UI exposes the same scope as **Find → Saved agent reasoning**. It searches
decoded saved thinking, analysis-channel text and reasoning summaries; hits
identify summaries through `reasoning_format`. `reasoning_coverage` reports
pending normalization and retained records. `get_search_capabilities` provides
source/provider coverage, including unavailable reasoning. Run the Library's
**Index saved reasoning** upgrade to extract older retained envelopes. Missing
or discarded source text requires reindexing available transcripts/captures;
normalization completeness never proves complete source history. See
[Agent text search](agent-text-search.md).

The **Repair message search** Library upgrade repairs retained Claude parent and
child links, exposes successfully delivered `SubagentHandback` reports as cited
assistant replies, and refreshes lexical postings for tool/context envelopes.
It resumes after interruption and preserves original message IDs, raw evidence,
tool events, and reconciled usage. New ingestion applies these repairs directly;
older retained records need the upgrade or a normal source reindex. Neither
startup nor a search runs the historical repair synchronously.

Token and phrase searches treat JSON-encoded whitespace in tool/context strings
as separators, so a phrase after `\n` is searchable. Phrases stay within one
JSON string instead of joining separate fields or content blocks. Match byte ranges still
refer to the original stored message. Literal and regex modes continue matching
those original bytes, including JSON escape sequences.

`search_messages` searches indexed message text lexically, without semantic
fallback, title substring matches, a recent-message cutoff, or a top-500
candidate limit. Repository, conversation, source, provider, role, kind, and
message-date filters are applied before pagination. It returns timestamps,
conversation coverage, message IDs, and original evidence locators. For example:

```json
{"query":"\"AWS account\"","repository":"xlsx-collect","roles":["user"],"from":"2026-05-01","to":"2026-05-31","limit":20,"max_output_tokens":1800}
```

The default `match_mode: "terms"` requires every unquoted term and honors
quoted phrases. `match_mode: "phrase"` treats the whole query as one phrase.
Punctuation-only tokens are ignored; a query containing no letters, digits, or
combining marks is rejected with `query must contain searchable words`.
Queries retain Unicode letters, digits, and combining marks, including accented
words and CJK text. Matching follows SQLite FTS tokenization: it is
case-insensitive and phrases match consecutive tokens, not exact punctuation
or bytes. FTS operators are
treated as ordinary terms, not executable query syntax. Date bounds apply to
**message timestamps**, not conversation start dates; dates are UTC and an
upper date includes the entire day. Undated messages are excluded only when a
date bound is supplied. Results are oldest first, with message IDs breaking
timestamp ties.

Follow `next_offset` with the same query and filters until it is null. `total`
counts all matching indexed messages, including mirrored source copies;
returned rows are not collapsed across sources. Output budgets may shorten a
page, but its continuation advances only over delivered rows. A budget too
small for one result returns an explicit error instead of a stuck cursor.
Pagination assumes the archive is unchanged between calls. Completing a search
establishes only what is present in the index, not what happened outside it.

`get_archive_status` lists known catalog sources across hosts with coverage,
pending counts, errors, and explicit stale reasons. It distinguishes the latest
recorded `last_index_at` from `last_successful_index_at`, because a failed sync
can still write some data. `last_sync_at` is the last successful automatic sync.
`last_capture_at` is when source bytes were last preserved, ignoring no-op
captures; a null or omitted capture timestamp means unknown, not no capture.
`capture_times_available` indicates whether this connection has a configured
capture root. This read-only tool never starts capture, indexing, or repair.

Use `source`, `host_id`, or `stale_only` to narrow its source list, and page with
`next_offset`. Its summary `status`, `local_sources`, and `stale_sources` refer
to the current host and remain unchanged by those filters. Other-host counts
are separate. The age check uses the newer of the last successful index and
successful automatic sync, exposed as `last_checked_at`; `lag_seconds` measures
time since that check. A successful no-op sync proves the source was checked
without inventing a newer `last_index_at` or `last_successful_index_at`. Failed
attempts do not advance this check. Staleness includes an age check older than
24 hours, unknown or
incomplete coverage, pending records, and recorded index or sync errors. An
archive with no known local sources is not reported as current.
The freshness summaries on `search_messages`, `search_conversations`, and
`search_work` use this same source-level logic,
including automatic-only sources, newer automatic index times, and sync errors.

Each message or conversation search result includes freshness attributed to its
recorded conversation sightings, keyed by **host and source name**. Work-search
results use workspace sightings. A source's sync failure does not make unrelated
results stale. `conversation_indexed_at` and `workspace_indexed_at` describe
catalog indexing; `last_sync_at` describes successful automatic synchronization;
`source_last_capture_at` describes the latest preserved bytes for that source,
**not the capture time of that individual message**. `evidence_capture_at` remains
null where no exact capture association is recorded. `last_observed_at` is a
catalog sighting, not a capture timestamp. Missing source attribution has status
`unknown`, even if the global summary is current. For very small conversation
search budgets, cards retain a compact status and a `get_conversation_overview`
handle for full attribution and lineage.
Source previews are bounded and carry `source_count`, `sources_truncated`, and
`source_attribution_access` when necessary. Follow that paged work-detail handle
to recover the full host/source associations, then use `get_archive_status` to
inspect each source. An overview too small for metadata returns an explicit
budget error, not an oversized response.
Overview budgets prioritize the cited request and last-response previews:
optional provenance is reduced or omitted before those texts are shortened.
`provenance_truncated` marks this omission; request a larger overview budget to
recover the additional lineage and freshness details.

`get_conversation_messages` and its `get_conversation_excerpt` alias now return
readable `kind: "message"` turns for unanchored windows by default, avoiding raw
envelopes and large signatures. Anchored `around_message_id` reads default to
all kinds, preserving cited tool calls and nearby results. Supply `roles` to
narrow speakers, or `kinds` to select other records, for example
`["message","tool_call","tool_result"]`. Use
`kinds: ["all"]` for the previous unfiltered window behavior. Offsets and
continuations count messages **after filtering**. Every window returns its
effective `kinds` and any specified `roles`. To page forward, set `offset` to
`next_offset`, copy the returned `kinds` and `roles`, and omit `around_message_id`.
Keep `conversation_id`, `limit`, and `max_output_tokens` unchanged; stop when
`next_offset` is null. In particular, an anchored default returns
`kinds: ["all"]`: omitting that filter on the next read would switch to the
unanchored message-only default and change the offset space. Resending the
anchor recenters the window instead of paging forward. An `around_message_id` anchor
can refer to a kind excluded by an explicit filter; the window shows nearby
included turns. A direct `message_id` read defaults to all kinds so an evidence handle always remains
readable; explicit role/kind filters still apply. Continue long text with
`text_offset` set to the returned `next_text_offset`.
Windows automatically shorten an oversized first message to a partial text
chunk with `next_text_offset`; continue that message with `message_id` before
moving to `next_offset`. Both window and direct reads preserve whitespace and
Unicode character offsets. If even the metadata cannot fit, the tool explicitly
asks for a larger budget instead of returning an empty, non-advancing page.

### Work details and worktree provenance

`get_work_detail` now defaults to a bounded `identity` section instead of
returning every collection in one response. `available_sections` lists supported
projections: `identity`, `conversations`, `lineage`, `agent_sessions`, `changes`,
`outcomes`, `receipts`, `metrics`, `metric_ledger`, `attempts`, `handoffs`, `prs`,
`sightings`, `conversation_sightings`, and `identity_links`. Request each section independently and page
with `next_offset`, preserving the workspace ID, section, and other arguments.
No fixed ledger or receipt cutoff applies. Transcript messages remain behind
`get_conversation_messages` handles.

Long string fields are previews with `truncated_fields` metadata. For lossless
recovery, supply the section, the row's `item_offset` as `offset`, its `field`, and
`text_offset`; advance with `next_text_offset` until null. Offsets are Unicode
character counts and preserve whitespace. For example:

```json
{"workspace_id":"workspace_…","section":"receipts","offset":0,"field":"retained_json","text_offset":240,"max_output_tokens":1800}
```

`trace_worktree` accepts a `query` containing a path, basename, branch, or agent
ID, optionally filtered by repository. It prioritizes exact metadata, aliases,
and recorded path-component matches. If no metadata matches, it uses indexed
phrase candidates with a case-sensitive literal check, never semantic fallback
or a full archive text scan. That fallback follows FTS token boundaries and
cannot find unindexed text or arbitrary substrings within tokens. Its
`search_scope` and `lookup_strategy` make the coverage explicit. Known-entity
results include `reference_search_access` for additional transcript references
via `search_messages`. It also finds metadata-only workspaces with no conversations.
Page results with `next_offset`; zero results mean no matching archived evidence,
not that the worktree never existed. `search_work` remains ranked lexical/semantic
discovery and labels that mode explicitly; prefer `trace_worktree` for identifiers.

Results provide agent and native parent IDs, originating workspace metadata,
assignment and report message handles, recorded first/last activity, recorded
branch/head, and explicitly labeled commit/branch references extracted from
cited messages. Reference previews and extraction are bounded, not exhaustive;
read the report or cited message for complete context. Conversation overviews and
ordinary conversation search cards also expose structured parent lineage.
These are **recorded references**, not a claim that the named agent created the
worktree. Reports do not verify current Git state, branch integration, active use,
or safe deletion. The tool never inspects, mutates, or deletes a live worktree.

**No open catalog between requests.** An agent client keeps its MCP server
process for the whole session, so the server never holds the catalog open
while idle, which would keep a release from closing it. For each `tools/list` and `tools/call` it rereads the
configuration and then:

- if the Pharos service for that library is running, forwards the request to
  it (`POST /api/mcp/rpc` on the loopback port, authenticated with the
  library's `api_token`). The service answers from its open catalog and records
  the call. A service with a different catalog open declines, and the server
  falls back as below;
- otherwise opens the catalog for that one request and closes it again. This
  open skips the migrations and backfills a full open runs when the catalog was
  last initialized by this exact build, and reruns them for another build of
  the same schema version. It never migrates: a call on an older catalog fails
  with `This library needs to be opened by the Pharos app once to upgrade it`,
  and a newer one is refused unchanged. One process initializes a catalog at a
  time (an `flock` on `.initialize.lock` beside it); a call that finds another
  process doing so, such as the service upgrading the catalog, waits up to 2
  seconds and then fails with `Pharos is upgrading this library's catalog`.

The library guards above run before such an open, and a missing catalog is
never created. The volume check takes about 0.1 s, so it is skipped while the
library directory is the one on the same device that last passed it.

**Library not connected.** `pharos mcp` starts and keeps running while the
library is unavailable. `initialize` and `tools/list` still answer, and tool
calls fail with an error such as `Pharos library is not connected:
/Volumes/euclid is not mounted`. The first call after the drive is back
succeeds, for a server that does not run from the library's drive (a per-user
install's, or a development build's with `--config`). The MCP switch applies
whenever the catalog is reachable.

A drive pulled while a call has the catalog open makes that call fail with
`Pharos library disconnected: …`. The server then replaces itself with a fresh
process (same PID and stdio, so the client stays connected), because SQLite's
state for that file is unusable afterwards. When the service releases the
library for an eject, it leaves `.released` beside the catalog; for 30 seconds,
or until the library is served again, calls report the library as released
rather than reopening the catalog while the drive unmounts.

The catalog retains the latest 5,000 MCP tool calls. History records tool name,
an allowlisted and shortened argument summary, success or error, result count,
response bytes, approximate output tokens, and duration. It does not store
response bodies. The MCP call-history query-table supports field filters, sorts,
saved views, paging, and aggregate metrics by tool or time period, including
response sizes, errors, and truncation.

The native `tl1` source is read-only and discovers currently registered installations.
Its `path` names either TL1 registry file in TL1's state directory (`~/.tl1`).
Pharos reads both, as TL1 does: every installation in `registry.json`, then
each project in `workspaces.json`, which TL1 releases before `registry.json`
kept, that no installation has registered yet. A `workspaces.json` project's
database and transcripts are where its `tl1.json` puts them (`db_path`,
`transcripts_dir`), by default `<project>.db` and `<project>/transcripts` beside
the registry. Such a project has no installation ID, so Pharos identifies it by
its database path. When a later TL1 registers the project, it gives it a new
installation ID, and Pharos then indexes its tasks again under that ID.

### Mothballed reclamation keys

TL1 reclamation is mothballed (see [`reclamation/README.md`](reclamation/README.md)).
The service still parses `upcoming_days`, `eligible_days`, `snooze_days`,
`enable_reclamation`, `release_hook_proven`, `tl1_url`, and `tl1_token` so
existing configuration files keep loading, but none of them has any effect in
the default build. When reclamation resumes, the old rules apply: `volume_id` is
mandatory, `enable_reclamation = true` authorizes the scheduler, and
`release_hook_proven = true` asserts that the owner hook passed the contract
tests. Both flags and a configured hook are required, and release authority
comes only from owner-produced `tl1-export` records.

# Repository identities

Pharos normalizes Git remotes across SSH, HTTPS, case, `.git`, and trailing
slashes. It retains every observed URL and local checkout path. A root commit
alone is never enough to merge repositories. Rows are one repository when they
share any of:

- a GitHub numeric ID (see below), which follows a repository through renames
  and moves between owners;
- a remote or config alias;
- a root commit and a host and owner (a rename within one owner); or
- a root commit and a clone on this Mac (signal `shared checkout`): the same
  checkout that has had both remotes over time means the remote moved, for
  example `gbdubs/excel-corpus` to `Pythia-Software/excel-corpus`. A fork
  lives in a checkout of its own and never matches this way, and a remote that
  is a local path (a TL1 `origin.git`) never counts.

A repository row with no remote (for example a TL1 project or a Conductor
workspace captured without an origin) joins a group of rows that have remotes
when its location points to exactly one such group:

- its location is a clone path of a row in that group, or a worktree in one of
  the in-clone layouts `<clone>/.conductor/<name>`,
  `<clone>/.task-worktrees/<name>`, `<clone>/.candidate-worktrees/<name>`, or
  `<clone>/.claude/worktrees/<name>`; or
- its location is a Conductor workspace, `conductor/workspaces/<dir>/<name>`,
  and `<dir>` is claimed only by that group's workspaces.

Ambiguity is judged per group, after forge, remote, alias, root-commit, and
shared-checkout grouping: two rows that claim the same path but belong to the
same repository (such as an old and a renamed remote) do not block the match,
while rows in two different groups (such as a fork and its parent) do. When
several groups claim the path and it is a checkout on this Mac, its current
`origin` picks the group whose remotes include it; only if that cannot decide
does the row stay separate. Paths nested more deeply, such as a scratch
repository under a workspace's `.context`, match only a row named after the
Conductor directory (the name Pharos gives a row when Git says nothing else),
and a row whose remote is a local path (a TL1 `origin.git`) is never attached. When the location is a
checkout on this Mac, its current `origin` and root commit must agree with the
group. The group keeps the name and ID of a row with a remote, even when a
remoteless row has more workspaces.

Remoteless rows that no group claims still merge with each other: rows of the
same name, with no conflicting root commit, that share a clone (a worktree
counts as its clone) or a Conductor repository directory are one repository,
and join the group their siblings attached to. Ingest applies the same rules,
so a new workspace never creates a row for a repository that already has one.
A new remoteless row gets an ID from its name and its Conductor directory or
clone, not from each worktree it was seen in.

When the `gh` command-line tool is signed in, Pharos asks GitHub for the
numeric ID and current name of github.com repositories, which is how a rename
such as `gbdubs/alexandria` to `Pythia-Software/pharos` is recognized. The
library upgrade's repository step and `pharos repositories --merge` (dry run
or `--apply`) ask about every github.com repository. The **Repositories &
merges** background item asks only about repositories not resolved yet (new
rows from indexing), whether it runs on its schedule, from Index changes or
from Capture & index, and merges the rows that turn out to be one repository.
Ingest itself makes no network requests. Requests are paused between calls, cached,
and stop when the service stops; a repository GitHub cannot resolve (private,
deleted) is not asked about again for six hours. `gh` is found on `PATH` and in
`/opt/homebrew/bin`, `/usr/local/bin`, `/opt/local/bin`, `/usr/bin`, and
`~/.local/bin`. When it is missing or not signed in (`gh auth login`), everything
works without GitHub; renamed repositories may stay separate until it is. The
old `resolve_repository_forge` key is ignored.

Reading pull request reviews is a separate, opt-in use of `gh`:
`pull_request_reviews_enabled = true` (the Pull request reviews switch in
Settings → Background Processing) lets a scheduled background item ask GitHub
for the reviews and comments on pull requests your workspaces opened or
committed to, and store them in the library. It is off by default. See
[Pull request reviews](pull-request-reviews.md).

For a rename whose old checkout is gone and whose forge redirect cannot be
resolved, add explicit aliases to `library.toml` or `archive.toml`:

```toml
[repositories.aliases]
"github.com/gbdubs/alexandria" = "github.com/pythia-software/pharos"
"github.com/gbdubs/pharos" = "github.com/pythia-software/pharos"
```

An old display name can also be used as a key when it uniquely identifies the
repository. SSH and HTTPS URL keys are normalized with slug keys, including
case and `.git` suffixes. Slug keys are safer for common names.

To keep an exceptional row separate, list its repository ID:

```toml
[repositories.separate]
"repo_example" = true
```

`pharos repositories --merge --dry-run` opens the catalog read-only and prints
the proposed groups and matching signals. It uses authenticated `gh` to resolve
GitHub redirects, with a short pause between requests. Without `gh`, it uses
stored forge IDs, remotes, local checkouts, and config aliases. Review the
groups before running `pharos repositories --merge --apply`. The apply command
keeps each group's survivor ID, moves workspace, pull-request, and tool-call
references, and marks affected Library rows and the Tools rollup for refresh.
The operation is idempotent. It does not run during ordinary ingest; the
[library upgrade](releases-and-updates.md#upgrading-an-existing-library) runs
it, and offers it again when a version of Pharos changes how repositories are
recognized.


### Experimental retained input acquisition

Index changes, CLI ingest and API sync use live filesystem readers by default.
`retained_input_capture = true` in a source's `[sources.options]` enables the
experimental filesystem pipeline. It keeps every immutable inventory, including
complete earlier copies of growing files, and has no collector. It is not a
production timer default. `sqlite_record_capture = true` is the independent
opt-in for SQLite acquisition and row export during explicit Capture; ordinary
Capture retains its bounded native snapshot policy without scanning database
rows. Capture & index remains the default way to preserve before indexing.
Legacy preservation gaps are reported separately from pending acquisition;
a successful capture alone does not prove preservation of older indexed reads.

### Historical preservation

`pharos history-backfill plan` is a scoped read-only inventory. Explicit
`prepare`, `resume`, `rebuild`, `verify` and protection-release operations are
documented in [Historical preservation jobs](capture-history.md). Preparation
requires a reviewed plan, a rollback destination on another physical drive,
and explicit disk budgets. It pauses native snapshots only for selected sources;
interrupted/unresolved jobs keep their pins and explain pending captures.
Catalog-derived rescue is labeled separately from raw-source preservation.
