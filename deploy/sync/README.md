# Self-host Daymark sync

Run one server per workspace. Anyone with the bearer token can read the entire change history and change or delete notes. Keep backups of both the local workspace and the server volume. Deletions leave tombstones and earlier bodies in the server log.

The desktop app and its MCP server stay offline. Only the separate `daymark-sync` command connects to the network. Blood 0.0.26 marks its TLS stack as unaudited. Both ends of this command use HTTP. Keep plaintext on loopback, a private container network, or a Tailscale tunnel.

## Build the command

From the repository root, run these commands on a supported Daymark build host.

```sh
bash scripts/install-toolchain.sh
bash scripts/bootstrap.sh
mkdir -p .build
bash scripts/store.sh build daymark_sync_cmd.main --release -o .build/daymark-sync
```

Set `DAYMARK_SYNC_TOKEN` to the same random secret on each device through your secret manager. Use a single printable ASCII string without spaces. The optional `--token` flag overrides the variable and may appear in process lists.

## Start the server

For a local server, run the following command. The server refuses to start without a token. Use `--allow-unauth` only for disposable loopback tests.

```sh
.build/daymark-sync serve --data "$HOME/daymark-server" --bind 127.0.0.1:8787
```

For Docker Compose, run the following commands from the repository root. The named volume holds `/data/sync.sqlite` and its WAL. Mount it on only one server.

```sh
docker compose -f deploy/sync/docker-compose.yml up -d --build
curl -fsS http://127.0.0.1:8787/health
```

The health check returns `{"status":"ok"}` without credentials.

## Connect another device

Choose one protected path.

- For Tailscale, allow only your devices to reach the server. Bind the native server to its Tailscale IPv4 address and use that address in the HTTP URL. For the loopback-only Compose port, forward it over SSH through Tailscale with `ssh -N -L 8787:127.0.0.1:8787 user@tailnet-host`.
- For Caddy, point a domain at the server, set `SYNC_DOMAIN`, and open TCP ports 80 and 443. Run `docker compose -f deploy/sync/docker-compose.yml --profile https up -d --build`. Caddy terminates HTTPS. On a client that needs HTTPS, run a local Caddy proxy with `caddy reverse-proxy --from http://127.0.0.1:8787 --to "https://$SYNC_DOMAIN" --change-host-header`. Give Daymark the local HTTP URL.

## Sync a workspace

Back up your home before the first sync. Close the editor to flush unsaved changes. Set `home` to the folder containing `daymark.sqlite`. Use an empty directory on a new device.

```sh
home="$HOME/my-daymark"
remote=http://127.0.0.1:8787
.build/daymark-sync status --home "$home" --remote "$remote"
.build/daymark-sync sync --home "$home" --remote "$remote"
```

Use the same remote URL for each run on a device. The local database binds its sync cursor and last synced bodies to that URL. Never replace the server database with a different workspace under the same URL.

- `push` sends locally changed Markdown bodies and deletions. `pull` applies pages after the saved cursor. `sync` runs push followed by pull.
- If the server rejects a note with HTTP 400 or 413, the command continues with the other notes. It lists rejected IDs in `rejected` and on stderr, then exits with status 1.
- `status` reports local pending changes and whether the server has entries after the cursor. These can include your own pushes. Only a pull advances the cursor.
- If both devices edit a note, the server version keeps its ID. Look under `conflicts/` for your local copy. The next push sends that copy. If one device deletes a note while another edits it, the edited text survives.
- Sync covers note IDs and Markdown bodies. Titles and kinds are inferred on import. Preferences, attachments, and local revision history stay on the device.

## Recover after a server restore

An older server backup can leave clients ahead of the server. Notes deleted since the backup may reappear.

1. Pause sync and close Daymark on every device. Back up each entire client home, including any SQLite WAL files.
2. Stop the server. Delete any stale `sync.sqlite-wal` and `sync.sqlite-shm` files in the server data directory. Restore the backup for this workspace, then restart the server.
3. On each client, set `home` and `remote` as above. Clear the saved cursor and the last synced copies of your notes. Then sync again.

   ```sh
   sqlite3 "$home/daymark.sqlite" 'DROP TABLE sync_state; DROP TABLE sync_base;'
   .build/daymark-sync sync --home "$home" --remote "$remote"
   ```

4. Check the restored notes and any local copies under `conflicts/` before you resume regular sync.

## HTTP API

Use `Authorization: Bearer <token>` for both endpoints. Send JSON in UTF-8. The request body limit is 1 MiB including JSON encoding.

- `GET /v1/changes?since=0&limit=50` returns `changes` in increasing `sync_seq` order and `next_since`. Pass that cursor until the array is empty. The limit is 1 to 100 entries.
- `POST /v1/push` accepts up to 100 distinct note IDs in a JSON array. For example, send `[{"id":"notes/plan","base_rev":0,"deleted":false,"body":"Plan","updated_at":1}]`. Use Unix milliseconds for `updated_at`. New IDs start at revision zero. To delete, send an empty body and `deleted: true`.
- A successful response includes `accepted` and `conflicts`. Each record has the current `rev` and `sync_seq`. A stale base revision returns the latest server record in `conflicts` without changing that note.
