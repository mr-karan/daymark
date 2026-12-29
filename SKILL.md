# Daymark Agent Skill

Daymark is a local-first Markdown planner and notes desktop app written in pure Blood with a SQLite (WAL + FTS5) workspace store and an embedded stdio MCP server. It declares **no `.Net` capability** and is mechanically verified offline by `scripts/check-seal.sh`.

## Running the CLI & MCP Server

```bash
# Start the embedded MCP server over stdio (read-write)
daymark mcp --home /path/to/workspace

# Start in read-only mode (omits all write/UI-control tools)
daymark mcp --read-only --home /path/to/workspace

# Print ready-to-paste MCP client JSON configuration
daymark mcp setup --home /path/to/workspace

# Control a running desktop instance
daymark ctl --home /path/to/workspace state
daymark ctl --home /path/to/workspace open daily/2026-12-28
daymark ctl --home /path/to/workspace view tasks
daymark ctl --home /path/to/workspace theme nord
daymark ctl --home /path/to/workspace send open_find '{"query":"ferry"}'
daymark ctl --home /path/to/workspace send toggle_read_mode '{}'
daymark ctl --home /path/to/workspace send toggle_live_preview '{}'
daymark ctl --home /path/to/workspace send jump_line '{"line_index":12}'
daymark ctl --home /path/to/workspace screenshot review.png
```

## MCP Tools (20 total: 11 read-only, 9 write)

### Read-Only
- `daymark_workspace_info` — workspace path, local date, version, read-only flag, note count
- `daymark_notes_list` — list notes (optional `kind`: `daily`, `project`, `note`)
- `daymark_note_read` — read body, revision, summary, time blocks, and backlinks
- `daymark_note_outline` — list ATX headings (`level`, `text`, 0-based `line`)
- `daymark_search` — fuzzy + FTS5 search with `@person`, `#tag`, `kind:`, and `is:` filters
- `daymark_tasks_list` — list tasks (`status`: `open`, `done`, `overdue`, `all`, optional `note_id`)
- `daymark_timeline_get` — time blocks placed into overlap lanes for `YYYY-MM-DD`
- `daymark_revisions_list` — list saved body revisions, newest first
- `daymark_revision_diff` — unified diff between `from_rev` and `to_rev`
- `daymark_themes_list` — built-in and custom JSON themes plus active slug
- `daymark_ui_state` — last published desktop state snapshot

### Write & Live Control (omitted with `--read-only`)
- `daymark_note_write` — save Markdown (pass `expected_rev` for CAS, or `0` to create only)
- `daymark_note_patch` — guarded single-line edit (`note_id`, 0-based `line_index`, `expect`, `replacement`, optional `expected_rev`)
- `daymark_note_rename` — rename or move a note (`note_id`, `new_note_id`, optional `new_title`, `expected_rev`), preserving revisions and rewriting inbound `[[wikilinks]]`
- `daymark_note_delete` — delete a note and its revisions (optional `expected_rev`)
- `daymark_note_append` — append a single line to a note or `"today"`
- `daymark_task_toggle` — toggle task checkbox at a 0-based `line_index`
- `daymark_task_schedule` — set a task time range (`start_min`, `end_min` from midnight)
- `daymark_theme_set` — save a theme slug and apply it live in the desktop app
- `daymark_ui_control` — queue a desktop command (`open_note`, `switch_view`, `set_theme`, `open_palette`, `open_themes`, `open_revisions`, `open_capture`, `open_find`, `open_rename`, `close_overlays`, `toggle_read_mode`, `toggle_live_preview`, `jump_line`, `toggle_task`, `capture`, `screenshot`, `reload`)

## Recommended Editing Workflow

1. Call `daymark_note_read` (or `daymark_note_outline` for large notes) to get the current `rev` and exact lines.
2. Prefer `daymark_note_patch` for targeted line edits with `expect` and `expected_rev`. A stale guard fails safely without modifying the note.
3. Prefer `daymark_note_rename` over delete + write so all `[[wikilinks]]` (including `#heading`, `#^block`, and `|alias`) and revision history stay intact.
4. Screenshot names passed to `daymark_ui_control` (`cmd: "screenshot"`) must be new, non-hidden `.png` filenames inside `<workspace>/screenshots/`.
5. Daily note IDs use canonical lowercase `daily/YYYY-MM-DD`; path segments must stay `<= 200` bytes and total IDs `<= 240` bytes.
