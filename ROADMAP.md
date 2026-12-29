# Daymark Roadmap

Daymark is a native, local-first Markdown planner and notes app written in pure Blood. Core `daymark` stays offline-sealed with zero `.Net` capability and zero custom C or Objective-C shims.

## Shipped Baseline

### `v0.1.0-blood.1`

- Native macOS `arm64`, Linux `arm64`, and Linux `amd64` binaries built in pure Blood `0.0.25`.
- Daily notes, proportional timeline with overlap lanes, live preview, source editing, and read-only Markdown rendering.
- SQLite WAL storage with FTS5 full-text search, append-only `note_revisions` diffs, and Markdown import/export/backup.
- Wikilinks (`[[Note#Heading]]`, `[[Note#^block-id]]`), local image embeds, outline rail, rename rewriting, in-note find, and history navigation.
- 10 built-in themes plus custom JSON themes.
- Embedded stdio MCP server (`daymark mcp`, 20 tools) and live GUI control (`daymark ctl`).
- Measured baseline on macOS `arm64`: 94 tests passing, 0 lint findings, `warm_allocs=0` on `ui_scene_redraw` and `reader_scene_redraw`.

## Milestone `v0.2.0-blood`

Tracked on GitHub using Epics, linked sub-issues, and stacked PRs.

### Stacked PR Order

1. **PR 1 (`feat/omnisearch`)** — [Epic #1](https://github.com/mr-karan/daymark/issues/1): Omnisearch ranking engine and Command-K upgrade
   - [#2](https://github.com/mr-karan/daymark/issues/2) Pure-Blood Omnisearch ranking engine (`BM25`, fuzzy fallback, diacritic folding, camelCase split, phrases, exclusions)
   - [#3](https://github.com/mr-karan/daymark/issues/3) Command-K Vault/In-file toggle, highlighted excerpts, Vim `j`/`k` navigation, and `Insert [[link]]`
2. **PR 5 (`feat/static-publish`)** — [Epic #13](https://github.com/mr-karan/daymark/issues/13): Static website publisher (`daymark publish`)
   - [#14](https://github.com/mr-karan/daymark/issues/14) Pure-Blood static site generator with Markdown, images, wikilinks, backlinks, TOC, tags, search index, feed, and dark/light CSS
   - [#15](https://github.com/mr-karan/daymark/issues/15) One-command deploy configs (`github-pages`, `cloudflare`, `netlify`, `caddy`, `docker`)
3. **PR 6 (`feat/sync-server`)** — [Epic #16](https://github.com/mr-karan/daymark/issues/16): Self-hostable sync server and client (`daymark-sync`)
   - [#17](https://github.com/mr-karan/daymark/issues/17) Standalone `daymark-sync` HTTP server with monotonic changelog and bearer token auth
   - [#18](https://github.com/mr-karan/daymark/issues/18) Delta sync client with conflict copies and Docker/Caddy self-host bundle
4. **PR 2 (`feat/keep-cards`)** — [Epic #4](https://github.com/mr-karan/daymark/issues/4): Google Keep-style Cards UX and Slash Command menu
   - [#5](https://github.com/mr-karan/daymark/issues/5) Schema v4 migration for `pinned`, `archived`, and `color` card metadata
   - [#6](https://github.com/mr-karan/daymark/issues/6) Multi-column Cards view (`Cmd+6` / `Ctrl+6`) and Editor `/` slash command menu
5. **PR 3 (`feat/project-management`)** — [Epic #7](https://github.com/mr-karan/daymark/issues/7): Cross-project task management and recurrence
   - [#8](https://github.com/mr-karan/daymark/issues/8) Priorities (`!`/`!!`/`!!!`), due-date buckets (`Overdue`, `Today`, `Upcoming`, `Someday`), and recurring tasks
   - [#9](https://github.com/mr-karan/daymark/issues/9) Upgraded Projects Hub and cross-project Kanban board (`Cmd+5` / `Ctrl+5`)
6. **PR 4 (`feat/mcp-v2-dx`)** — [Epic #10](https://github.com/mr-karan/daymark/issues/10): Agent-native MCP v2 and CLI/UI DX toolkit
   - [#11](https://github.com/mr-karan/daymark/issues/11) 5 new MCP tools (25 total), MCP Resources, and MCP Prompts
   - [#12](https://github.com/mr-karan/daymark/issues/12) `daymark doctor [--repair]`, `daymark stats`, `daymark mcp prompt`, shell completions, and `Cmd+/` Cheat Sheet
7. **PR 8 (`fix/persona-ux-polish`)** — [Epic #29](https://github.com/mr-karan/daymark/issues/29): UX, onboarding, reliability, and copy polish (6-persona audit)
   - [#30](https://github.com/mr-karan/daymark/issues/30) Canonicalize note IDs, fix backlinks, rename history, and MCP/security guards
   - [#31](https://github.com/mr-karan/daymark/issues/31) Editor wrap, Read-mode find/checkboxes, timeline overlap, and keyboard/Linux polish
   - [#32](https://github.com/mr-karan/daymark/issues/32) POSIX `--help`, unified stderr, flag validation, asset round-trip, and Linux packaging
   - [#33](https://github.com/mr-karan/daymark/issues/33) Clean-copy UI string cuts, jargon removal, and non-Terminal install guide
8. **PR 7 (`feat/landing-page`)** — [Epic #19](https://github.com/mr-karan/daymark/issues/19): Landing page and Agent Setup Prompt showcase
   - [#20](https://github.com/mr-karan/daymark/issues/20) Static landing page (`site/`) and GitHub Pages workflow

## Milestone `v0.3.0-blood`

Tracked under [Epic #21](https://github.com/mr-karan/daymark/issues/21): Post-v0.2 roadmap backlog.

- [#22](https://github.com/mr-karan/daymark/issues/22) End-to-end encrypted sync envelopes
- [#23](https://github.com/mr-karan/daymark/issues/23) Offline-first mobile and web PWA client
- [#24](https://github.com/mr-karan/daymark/issues/24) OCR and PDF attachment indexing
- [#25](https://github.com/mr-karan/daymark/issues/25) Optional Vim modal editing mode
- [#26](https://github.com/mr-karan/daymark/issues/26) Two-way CalDAV and ICS calendar sync
- [#27](https://github.com/mr-karan/daymark/issues/27) Scriptable hooks and workspace plugins
- [#28](https://github.com/mr-karan/daymark/issues/28) Notarized macOS builds and Homebrew/AUR/Flatpak packages

## Engineering Invariants

- Every `.blood` file under `src/` and `cmd/` stays at or below 800 lines.
- `scripts/test.sh` enforces tests and `ok: 0 lint findings`.
- `scripts/check-seal.sh` verifies core `daymark` declares no `.Net` capability and links no network APIs. Network code lives only in standalone `src_sync/` and `cmd/daymark_sync/`.
- Hot UI redraw benchmarks (`ui_scene_redraw` and `reader_scene_redraw`) maintain `warm_allocs=0`.
- Zero custom C or Objective-C shims.
