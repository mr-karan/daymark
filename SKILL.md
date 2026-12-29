# Daymark Agent Skill

Daymark is a local-first Markdown planner and notes desktop app written in pure Blood with a SQLite (WAL + FTS5) workspace store and an embedded stdio MCP server. It declares **no `.Net` capability** and is mechanically verified offline by `scripts/check-seal.sh`.

## Running the CLI & MCP Server

```bash
# Start the embedded MCP server over stdio (read-write)
daymark mcp --home /path/to/workspace

# Start in read-only mode (omits all write/UI-control tools)
daymark mcp --read-only --home /path/to/workspace

# Print setup instructions and a read-only configuration
daymark mcp prompt
daymark mcp setup --home /path/to/workspace --read-only
# Choose claude, codex, cursor, opencode, or json (default)
daymark mcp setup --format codex --read-only --home /path/to/workspace

# Control a running desktop instance
daymark ctl --home /path/to/workspace state
daymark ctl --home /path/to/workspace open daily/2026-12-28
daymark ctl --home /path/to/workspace view tasks
daymark ctl --home /path/to/workspace theme nord
daymark ctl --home /path/to/workspace send open_find '{"text":"ferry"}'
daymark ctl --home /path/to/workspace send toggle_read_mode '{}'
daymark ctl --home /path/to/workspace send toggle_live_preview '{}'
daymark ctl --home /path/to/workspace send jump_line '{"line_index":12}'
daymark ctl --home /path/to/workspace screenshot review.png
```

## MCP tools

`tools/list` returns 25 tools in write mode and 14 in read-only mode. Check `daymark_workspace_info` for the workspace and access mode.

### Read-Only
- `daymark_workspace_stats` counts notes by kind, pinned and archived notes, tasks, unique tags and people, and revisions. It also returns the schema version.
- `daymark_omnisearch` ranks notes for a `query` with an optional `limit`. Use quotes for phrases or a minus sign to exclude terms. Match ranges use UTF-8 byte offsets in each snippet.
- `daymark_project_summary` returns project completion percentages, task counts, tags, and people. Pass `note_id` to select one project.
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
- `daymark_card_update` sets `pinned`, `archived`, or `color` for a `note_id`. Choose sand, sage, sky, lavender, rose, or amber. An empty string clears the color.
- `daymark_task_create` appends `text` to a `note_id` or `"today"`. Optional fields are `section`, `priority` (1 low to 3 high), `due` (YYYY-MM-DD), `every` (day, week, weekday, month), and `time_range` (HH:MM-HH:MM).
- `daymark_note_write` — save Markdown (pass `expected_rev` for CAS, or `0` to create only)
- `daymark_note_patch` — guarded single-line edit (`note_id`, 0-based `line_index`, `expect`, `replacement`, optional `expected_rev`)
- `daymark_note_rename` — rename or move a note (`note_id`, `new_note_id`, optional `new_title`, `expected_rev`), preserving revisions and rewriting inbound `[[wikilinks]]`
- `daymark_note_delete` — delete a note and its revisions (optional `expected_rev`)
- `daymark_note_append` — append a single line to a note or `"today"`
- `daymark_task_toggle` — toggle task checkbox at a 0-based `line_index`
- `daymark_task_schedule` — set a task time range (`start_min`, `end_min` from midnight)
- `daymark_theme_set` — save a theme slug and apply it live in the desktop app
- `daymark_ui_control` — queue a desktop command (`open_note`, `switch_view`, `set_theme`, `open_palette`, `open_themes`, `open_revisions`, `open_capture`, `open_find`, `open_rename`, `close_overlays`, `toggle_read_mode`, `toggle_live_preview`, `jump_line`, `toggle_task`, `capture`, `screenshot`, `reload`)

## Resources and prompts

Use `resources/read` with `daymark://today`, `daymark://tasks/open`, or `daymark://projects` for JSON. The `daymark://note/{id}` template accepts a percent-encoded note ID such as `projects%2FRiver`.

Call `prompts/get` with `daily_briefing`, `weekly_review`, `triage_inbox`, or `project_plan`. The last accepts an optional `note_id`. Resources and prompts work in both modes.

## Recommended Editing Workflow

1. Call `daymark_note_read` (or `daymark_note_outline` for large notes) to get the current `rev` and exact lines.
2. Prefer `daymark_note_patch` for targeted line edits with `expect` and `expected_rev`. Pass the full current line in `expect`. Daymark trims both ends before comparing. Blank input returns `Error.Usage` and a changed line returns `Error.Mismatch`.
3. Prefer `daymark_note_rename` over delete + write so all `[[wikilinks]]` (including `#heading`, `#^block`, and `|alias`) and revision history stay intact.
4. Screenshot names passed to `daymark_ui_control` (`cmd: "screenshot"`) must be new, non-hidden `.png` filenames inside `<workspace>/screenshots/`.
5. Daily note IDs use canonical lowercase `daily/YYYY-MM-DD`; path segments must stay `<= 200` bytes and total IDs `<= 240` bytes.
