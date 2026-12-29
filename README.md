<p align="center">
  <img src="assets/brand/daymark-logo.png" width="112" alt="Daymark logo">
</p>

<h1 align="center">Daymark</h1>

<p align="center">
  A fast, local-first Markdown planner and notes desktop app rewritten in <b>100% pure Blood</b> (<code>0.0.25</code>).<br>
  Daily notes, tasks, time blocks, projects, and a sealed offline stdio MCP server backed by SQLite (WAL + FTS5).
</p>

<p align="center">
  <b>Pre-release <code>v0.1.0-blood.1</code></b> · macOS Apple Silicon (<code>arm64</code>) &amp; Linux (<code>arm64</code>, <code>amd64</code>) · Zero custom C/ObjC shims · Zero <code>.Net</code> capability
</p>

## Highlights

- **Live Preview &amp; Read-Only Markdown**
  - Edit mode supports Live Preview (`⇧⌘L` / `Live | Source`) that hides markers on inactive lines and reveals raw Markdown on the active line.
  - Strict Read-only mode (`Ctrl+E` / `⌘E` or the `Edit | Read` toggle) renders headings, GFM tables, true strikethrough, `==highlight==`, fenced code blocks with language badges, clickable `[[wikilinks]]`/`#tags`/`@mentions`, time-block pills, and local image embeds decoded with pure-Blood `pkg/image`.
  - UAX#29 grapheme and word stepping (`ui.edit_step`), click-drag and double/triple-click selection, draggable scrollbar, `PageUp`/`PageDown`, document edge jumps, ordered-list and blockquote `Enter` continuation, in-note Find (`⌘F` / `^F`), and `[[` wikilink autocomplete.
  - In Edit mode, type `/` at the start of a line or after whitespace. Type to filter commands, then click one or use the arrow keys and Enter. Escape keeps the text you typed.
- **Cards**
  - Open Cards with `⌘6`, `Ctrl+6`, or `daymark --view cards`. Choose **Take a note** and press Enter after the title to create a note. Click a card to edit it or check a task directly on the card.
  - Pin notes, archive them, or choose a color. Click the selected color again to clear it. Card settings stay in the local workspace. Checklist changes sync with the Markdown.
- **Daily Planning &amp; Knowledge Graph**
  - Daily notes paired with a month calendar (ISO week numbers + task dots) and proportional overlap timeline (drag to create, move, resize, and complete time blocks).
  - Open Tasks (`⌘2`), Weekly Review (`⌘3`), People &amp; Tags (`⌘4`), Project Kanban Board (`⌘5`), Quick Capture (`⌘J`), Command-K fuzzy + FTS5 search (`⌘K`), and Revision History with unified diffs and restore (`⌘H`).
  - Clickable Heading Outline in the right rail, `[[Note#Heading]]` and `#^block-id` jumps, Back/Forward history (`⌥⌘[` / `⌥⌘]` on macOS, `Alt+←` / `Alt+→` on Linux), note rename with automatic inbound `[[wikilink]]` rewriting (`F2` / `⇧⌘R`), and note templates (`{{date}}`, `{{title}}`, `{{weekday}}`, `{{week}}`).
- **Themes &amp; Workspace**
  - 10 built-in themes plus custom JSON themes (`⇧⌘T`), drag-resizable sidebar, persisted UI state (theme, sidebar, mode, Live Preview, last note/cursor), Markdown import/export, standalone SQLite WAL backups, and `DAYMARK_STATS=1` session frame telemetry.
- **Agent-Friendly &amp; Sealed Offline**
  - Embedded stdio MCP server (`daymark mcp` / `daymark mcp setup` / `--read-only`) exposes **25 tools** (14 read-only and 11 write), note and task resources, and four planning prompts.
  - Live desktop control via `daymark ctl` and `daymark_ui_control` (including sandboxed screenshots inside `<workspace>/screenshots/`).
  - See [SKILL.md](SKILL.md) for the full CLI, `ctl`, and MCP tool reference.
  - Declares no `.Net` capability and is checked on macOS and Linux by `scripts/check-seal.sh` for forbidden network libraries and symbols.

The optional [self-hosted sync command](deploy/sync/README.md) runs separately. Only `daymark-sync` can connect to a remote server.

## Download &amp; Install

Grab the packages from the [Releases](https://github.com/mr-karan/daymark/releases) page (each archive ships with a `.sha256` file):

### macOS (`arm64`, macOS 15+)
- Download `Daymark-0.1.0-arm64.dmg` (or `.zip`) and drag `Daymark.app` into `/Applications`.
- Pre-release builds are ad-hoc signed and unnotarized; if Gatekeeper blocks a downloaded copy, run:
  ```bash
  xattr -dr com.apple.quarantine /Applications/Daymark.app
  ```

### Linux (`arm64` &amp; `amd64`)
- Install the Debian package (requires `libc6 (>= 2.38)`, e.g. Ubuntu 24.04+ / Debian 13+):
  ```bash
  sudo apt install ./Daymark-0.1.0-linux-amd64.deb
  # or Daymark-0.1.0-linux-arm64.deb
  ```
- Or extract `Daymark-0.1.0-linux-*.tar.gz` into `/` (installs under `/opt/daymark` with bundled `libwgpu_native.so`).
- Note: Linux builds are verified headlessly with software Vulkan (`lavapipe`); real Wayland/X11 sessions, IME, AT-SPI accessibility, and color emoji follow upstream Blood `0.0.25` `pkg/ui/linux` support.

## Agent &amp; CLI Usage

Press `⌘/` or `Ctrl+/` to open **Help**. The **Agent Setup** tab has commands you can copy. Run `daymark --help` for all flags or `daymark completions zsh` for shell completions. Bash and Fish are also supported.

Run `daymark stats --json` for workspace counts. Use `daymark doctor` to check SQLite, the search index, note IDs, desktop state, and custom themes. `doctor --repair` rebuilds the search index and clears the running flag after two minutes without a desktop update. It leaves note content and invalid theme files alone.

```bash
# Run the embedded MCP server over stdio
daymark mcp --home /path/to/workspace
daymark mcp --read-only --home /path/to/workspace

# Print setup instructions or a read-only client configuration
daymark mcp prompt
daymark mcp setup --home /path/to/workspace --read-only
daymark mcp setup --format codex --read-only --home /path/to/workspace

# Control a running desktop window
daymark ctl --home /path/to/workspace state
daymark ctl --home /path/to/workspace open daily/2026-12-28
daymark ctl --home /path/to/workspace send open_find '{"text":"river"}'
daymark ctl --home /path/to/workspace send toggle_read_mode '{}'
daymark ctl --home /path/to/workspace screenshot review.png
```

## Build from Source

```bash
bash scripts/install-toolchain.sh   # pins Blood 0.0.25 + upstream pkg/* (+ wgpu-native on Linux)
bash scripts/test.sh                # <= 800-line file budget, unit tests, lint
bash scripts/build.sh               # builds signed out/Daymark.app (macOS)
bash scripts/verify-ui.sh           # headless Metal renders, MCP smoke, seal check, --bench 7
bash scripts/release.sh             # packages out/release/Daymark-0.1.0-arm64.{zip,dmg}
bash scripts/docker-build-linux.sh all  # builds and verifies Linux arm64 + amd64 via Docker
```

## Measured Benchmarks &amp; Footprint (macOS `arm64`, `87fd3b5`)

| Metric | Result |
|---|---:|
| Unit tests &amp; lint | 94 passed, 0 failed, 0 lint findings |
| Packaged `Daymark.app` | 8.8 MB (7.8 MB executable) |
| Peak RSS (headless render) | 84.5 MB |
| `editor_1k_edit` | 1.67 µs median (3 warm allocs) |
| `markdown_timeline_1k` | 61.4 µs median (137 warm allocs) |
| `batch_fts_500` (WAL + FTS5) | 15.5 ms median |
| `store_fts_500` | 76.7 ms median |
| `mcp_tool_roundtrip` | 1.34 ms median |
| `ui_scene_redraw` (Edit + Live Preview) | 367 µs median (**0 warm allocs**) |
| `reader_scene_redraw` (Read mode) | 1.87 ms median (**0 warm allocs**) |
