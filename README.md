<p align="center"><img src="site/assets/brand/daymark-mark-128.png" alt="" width="84"></p>

<h1 align="center">Daymark</h1>

<p align="center"><strong>Plan your day. Keep every note.</strong><br>
Write in Markdown, move time blocks on a timeline and track tasks across projects.<br>
Your notes stay on your computer. Daymark works offline on macOS and Linux.</p>

<p align="center">
  <a href="https://github.com/mr-karan/daymark/releases">Download</a> ·
  <a href="https://mr-karan.github.io/daymark/">Website</a> ·
  <a href="https://mr-karan.github.io/daymark/docs/">Documentation</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="#agents">Agents</a>
</p>

<picture>
  <source media="(prefers-color-scheme: light)" srcset="assets/screenshots/daymark-light.png">
  <img src="assets/screenshots/daymark-dark.png" alt="Today’s note with the River Guide tasks, a calendar and a timeline.">
</picture>

## Download and install

Choose your package on [Releases](https://github.com/mr-karan/daymark/releases). This guide covers the v0.2 preview. Use the version number on your download in place of `0.2.0` in the examples.

### macOS 15 or later on Apple Silicon

1. Open the `arm64.dmg` disk image or extract the `arm64.zip` archive.
2. Drag **Daymark** into **Applications**. Open it there.
3. Apple hasn’t notarized the ad-hoc signed pre-release. If macOS blocks it, go to **System Settings → Privacy & Security → Open Anyway**. Confirm the prompt.

<details>
<summary>If macOS still blocks a verified download</summary>

Check the release checksum first. This Terminal command removes the quarantine flag from the app.

```sh
xattr -dr com.apple.quarantine /Applications/Daymark.app
```

Open Daymark again.
</details>

### Linux on amd64 or arm64

Choose `amd64` for x86_64 or `arm64` for aarch64. Open the matching Debian package in your installer. It requires `libc6 >= 2.38`. For example, on amd64 you can run

```sh
sudo apt install ./Daymark-0.2.0-linux-amd64.deb
```

For the `.tar.gz` archive, review the contents before extracting into `/`. It installs under `/opt/daymark` and adds a launcher in `/usr/bin`. See [Linux dependencies and archive instructions](site/docs/install.html#linux).

<details>
<summary>Verify a download</summary>

Save the matching `.sha256` file next to your package. Run the command for your platform. Check that it prints `OK`.

```sh
# macOS
shasum -a 256 -c Daymark-0.2.0-arm64.dmg.sha256

# Linux
sha256sum -c Daymark-0.2.0-linux-amd64.deb.sha256
```
</details>

## Your first 30 seconds

1. Choose **Today**. In Edit mode, add `- [ ] 15:30-16:00 Review the ferry map`.
2. Find the block on the right. Drag it to a free slot and watch the time change in the note.
3. Press **Cmd+K** on macOS or **Ctrl+K** on Linux. Type `river` and open the sample **River Guide** project.
4. Press **Cmd+2** or **Ctrl+2** to see the review alongside tasks from other notes.

[Walk through your first day](site/docs/getting-started.html) · [Keyboard shortcuts](site/docs/shortcuts.html)

## Screenshots

| Search across notes | Organize checklists |
| --- | --- |
| [![Omnisearch results for river](assets/screenshots/daymark-omnisearch.png)](assets/screenshots/daymark-omnisearch.png) | [![Notes and checklists in Cards](assets/screenshots/daymark-cards-light.png)](assets/screenshots/daymark-cards-light.png) |
| The project appears above notes that mention the river. | Pin a note or check a task directly on its card. |
| **Follow a project** | **Review formatted Markdown** |
| [![River Guide board](assets/screenshots/daymark-projects.png)](assets/screenshots/daymark-projects.png) | [![Ferry timetable in Read mode](assets/screenshots/daymark-read-rich.png)](assets/screenshots/daymark-read-rich.png) |
| Move a task between Planning, Active, Waiting and Done. | Read a table, code block and local image together. |

## Features

- [Daily notes and timeline](site/docs/daily-notes.html) put time blocks beside the day’s text. Quick Capture adds a task to today from any project.
- [Source, Live and Read](site/docs/editor-modes.html) let you see every marker, edit one line with the rest formatted, or read the finished note. Follow `[[links]]`, jump to headings and review saved revisions.
- [Omnisearch](site/docs/omnisearch.html) finds phrases, tags and fuzzy matches. Press Tab to search only the active note.
- [Cards and the slash menu](site/docs/cards.html) give you a Keep-style grid and shortcuts for tasks, tables and templates.
- [Tasks and projects](site/docs/tasks-projects.html) group work by priority and due date. Check off a task marked `every:week` to create the next occurrence.
- [Ten themes](site/docs/themes.html) include Nord, Catppuccin Mocha and Rosé Pine. You can add a custom palette.
- [Static publishing](site/docs/publishing.html) turns notes into a searchable site with `daymark publish`. Review all included notes before uploading.
- [Self-hosted sync](deploy/sync/README.md) moves Markdown changes between devices using a separate `daymark-sync` command.
- [Backup and export](site/docs/how-daymark-works.html#backup) let you keep a database snapshot or take your Markdown elsewhere.

## Agents

Press **Cmd+/** or **Ctrl+/** and choose **Agent Setup**. The embedded MCP server offers 25 tools, including 14 available in read-only mode. Your client can share note contents with its provider.

[Generate a client configuration](https://mr-karan.github.io/daymark/docs/mcp-agents.html) · [Agent guide](SKILL.md) · [CLI reference](site/docs/cli.html)

<details>
<summary>Connect a client or control a running window</summary>

On macOS, define a shortcut in Terminal for the current session.

```sh
daymark() { /Applications/Daymark.app/Contents/MacOS/Daymark "$@"; }
```

Print the setup prompt or generate a read-only configuration. Choose `claude`, `codex`, `cursor`, `opencode` or `json` for a generic client.

```sh
daymark mcp prompt
daymark mcp setup --format codex --read-only
```

After connecting, check `tools/list` and call `daymark_workspace_info` with `{}`. Confirm the home and access mode. For live desktop control, run these commands against the same workspace as the window.

```sh
daymark ctl state
daymark ctl send open_find '{"text":"river"}'
daymark ctl screenshot review.png
```

Use a new screenshot filename each time.
</details>

## Development

<details>
<summary>Architecture and offline seal</summary>

Daymark uses Blood 0.0.26 with no custom C or Objective-C shims. SQLite stores revisions and notes with a write-ahead log (WAL) and FTS5 search. Local Markdown images use `pkg/image`.

Core `daymark` declares no `.Net` capability. [The seal check](scripts/check-seal.sh) inspects manifests and checks the built executable for network imports. The MCP server uses stdio. The optional sync command has its own network boundary. See [security and privacy](site/docs/security.html).
</details>

<details>
<summary>Build, test and package</summary>

```sh
bash scripts/install-toolchain.sh
bash scripts/bootstrap.sh
bash scripts/test.sh
```

On macOS with Apple Silicon, build the app, exercise the UI and package the release.

```sh
bash scripts/build.sh
bash scripts/verify-ui.sh
bash scripts/release.sh
```

For both Linux architectures, run `bash scripts/docker-build-linux.sh all` with Docker. The Linux checks use headless rendering. They do not exercise every Wayland or X11 desktop.
</details>

<details>
<summary>Measured footprint and benchmarks</summary>

Apple M2 Pro, macOS arm64, Blood 0.0.26, release build at `331b8fe`. The executable at this commit still reports `daymark 0.1.0`. Measurements describe this checkout.

| Item | Bytes |
| --- | ---: |
| Packaged executable | 8,153,520 |
| App bundle, sum of files | 9,552,695 |
| Peak RSS, median of five fresh homes | 85,983,232 |

For memory, run `/usr/bin/time -l out/daymark --home "$(mktemp -d)" --headless-render sample.png --frames 3`. Peak RSS ranged from 85,868,544 to 86,474,752 bytes.

`.build/daymark --bench 5` reported zero errors. Warm scene steps use headless outline text and exclude display presentation.

| Benchmark | Median | Range | Warm allocations |
| --- | ---: | ---: | ---: |
| `ui_scene_redraw` | 312.42 µs | 308.75 to 332.63 µs | 0 |
| `reader_scene_redraw` | 1.577 ms | 1.570 to 1.597 ms | 0 |
| `cards_scene_redraw` | 121.04 µs | 120.75 to 121.21 µs | 0 |
| `mcp_tool_roundtrip` | 1.553 ms | 1.525 to 1.614 ms | 14,683 |
</details>

<details>
<summary>Refresh the website</summary>

The [site](site/index.html) serves directly as static files. On macOS with Xcode command line tools, refresh the captures after building the desired revision.

```sh
bash scripts/build.sh && bash scripts/capture-site-shots.sh
python3 scripts/check-site.py --update
python3 scripts/check-site.py
```

Set `DAYMARK_BIN` to select another build. The script otherwise uses `out/daymark`, then `.build/daymark`, or builds if neither exists. It uses a temporary workspace. Run the index update after changing docs headings or text.
</details>

[Roadmap](ROADMAP.md) · [Troubleshooting](site/docs/troubleshooting.html)
