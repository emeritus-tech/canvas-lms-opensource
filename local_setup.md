# Local Canvas setup (Docker)

This guide is for running this **customised Canvas fork** via Docker Compose. For what the fork adds beyond upstream Canvas, see [knowledge_base/feature-baseline.md](knowledge_base/feature-baseline.md).

Upstream Docker background: [Getting Docker](https://github.com/instructure/canvas-lms/blob/master/doc/docker/getting_docker.md) and [doc/docker/README.md](doc/docker/README.md).

### Critical notes

 * **Open source fork:** This repository layers **custom CSS, JavaScript, and UI shells** on top of Canvas. Local Docker setup only gets processes running; **operators still own** branding, asset hosts, GrowthBook, and any proprietary bundles they choose to wire in.
 * **Guidelines, not a turnkey build:** The documented flows are a **starting point**. **Code and UI may not work as-is** in your checkout—expect to **extend, modify, or update** Compose paths, env vars, and the app when you merge upstream or change infrastructure.
 * **Upstream baseline:** This tree tracks a customised Canvas **aligned with the Instructure Canvas LMS 2024-01-31 release**; upgrading Canvas or Ruby/Node stacks may require extra steps not covered here.

---

## Prerequisites

- **Docker** and **Docker Compose** (v2 plugin: `docker compose`, or standalone `docker-compose`).
- Enough disk and RAM for asset compilation (several GB free; Compose file may reserve ~8 GB for the app service).
- A clone of this repository.

---

## 1. Compose file and environment template

**Canonical Compose file (tracked in repo):** `deploy/docker-compose.development.yml`

Always run Compose **from the repository root** (parent of `deploy/`). The file uses `..` paths so build context and the app bind mount point at the repo root; Postgres data lives under **`docker-compose/pg_data/`** (create the directory on first run or let Postgres create it; it is gitignored).

Copy the environment template to the repo root and edit it before running database and asset steps (set **`SHARED_DIR`**, **`ENCRYPTION_KEY`**, etc.):

```bash
cp deploy/.deploy.env.example .deploy.env.development
```

**First start:** bring up the web service (Compose resolves paths from the repo root; Postgres starts as a dependency of `web_new`):

```bash
docker-compose -f deploy/docker-compose.development.yml --env-file deploy/.deploy.env.example up web_new
```

Use `docker compose` instead of `docker-compose` if you use the v2 plugin. After you edit **`.deploy.env.development`** (especially **`SHARED_DIR`**), prefer **`--env-file .deploy.env.development`** for `up` and for **`$CANVAS_COMPOSE`**. Use **`up -d web_new`** if you want the stack in the background while you run **`docker compose … exec web_new …`** from another shell.

Optional: copy the Compose file to the repo root if you prefer a shorter `-f` flag:

```bash
cp deploy/docker-compose.development.yml ./docker-compose.development.yml
# Then use -f docker-compose.development.yml instead of -f deploy/docker-compose.development.yml
```

For the rest of this guide (after you have edited **`.deploy.env.development`**), set:

```bash
export CANVAS_COMPOSE="-f deploy/docker-compose.development.yml --env-file .deploy.env.development"
```

**Legacy:** `docker-compose.development.latest.yml` at the repo root is an alternate layout with the same services; prefer `deploy/docker-compose.development.yml` so paths and documentation stay aligned.

---

## 2. Edit `.deploy.env.development`

Edit **at least**:

- **`SHARED_DIR`** — absolute path to the host directory that will hold build outputs, logs, and uploaded files (see step 3).
- **`ENCRYPTION_KEY`** — must be set; use a long random secret (see upstream Canvas installation docs).
- **`POSTGRES_PASSWORD`**, **`CANVAS_DATABASE_*`** — database connection must stay consistent between Postgres and Canvas (`CANVAS_DATABASE_PRODUCTION` is the database name Rails will use).
- **`USER_ID`** — on Linux, often your uid (`id -u`) so mounted volumes are writable.
- **`CANVAS_HTTP_PORT`** — host port for the app (e.g. **`3002`** → `http://localhost:3002`). The values in `deploy/.deploy.env.example` are placeholders; adjust every variable for your environment.

**RCE:** The stack includes **`canvasrceapi`** (Rich Content Editor). Ensure **`ECOSYSTEM_KEY`** and **`ECOSYSTEM_SECRET`** match between `.deploy.env.development` and that service (they are interpolated from the same env file). Point **`RICH_CONTENT_SERVICE_HOST`** / **`RCE_DOMAIN`** at a URL the browser can reach (often `http://localhost:<RICH_CONTENT_SERVICE_PORT>`).

**`COMPOSE_FILE`** inside `.deploy.env.development` is optional when you pass `-f` and `--env-file` on the command line as above.

---

## 3. Shared data directory

The Compose file bind-mounts many subdirectories under **`SHARED_DIR`**. Create a dedicated folder (example: `/path/to/canvas-shared/data`).

From the **parent** of the folder that will contain `data` (if `SHARED_DIR` is `/path/to/canvas-shared/data`, work from `/path/to/canvas-shared`):

```bash
mkdir -p data
/path/to/canvas-lms/deploy/create_shared_folders.sh
```

`create_shared_folders.sh` creates the expected subfolders under `./data`. Then set in `.deploy.env.development`:

```bash
SHARED_DIR=/path/to/canvas-shared/data
```

**Postgres data:** With `deploy/docker-compose.development.yml`, Postgres stores data under **`docker-compose/pg_data/`** at the repo root. No path outside the repository is required:

```bash
mkdir -p docker-compose/pg_data
```

**TLS:** The Compose file bind-mounts **`certs/`** at the repo root into the app container (`./certs` → `/usr/src/certs/`). Create the directory or add certificates as needed for your setup.

---

## 4. Config YAML templates (required before first run)

From the **repository root**:

```bash
sh deploy/deploy_init.sh
```

This copies `deploy/config/*.yml` into `config/`. Re-run after template changes or a clean checkout if those files are missing.

---

## 5. Build images

```bash
docker compose $CANVAS_COMPOSE build
```

---

## 6. Database: empty install vs restore dump

### Option A — New database (no dump)

1. **Start the stack** (same as §1): from the repo root, with the example env file for a first pass or **`.deploy.env.development`** once you have edited **`SHARED_DIR`** and secrets:

   ```bash
   docker-compose -f deploy/docker-compose.development.yml --env-file deploy/.deploy.env.example up web_new
   ```

   Prefer **`--env-file .deploy.env.development`** after you copy and edit the template so **`SHARED_DIR`** and credentials are correct.

2. **Migration ordering workaround + DB + assets (some Canvas versions / first-time setup without a dump)**  
   Certain migrations can conflict on a fresh tree. Run this sequence **once** from the **app root inside `web_new`** (adjust migration filenames if your upstream revision differs). Commands are in this order on purpose:

   ```bash
   docker compose $CANVAS_COMPOSE exec web_new bash -lc '
     set -e
     cd /usr/src/app
     bundle exec rake db:create
     mv db/migrate/20210823222355_change_immersive_reader_allowed_on_to_on.rb . 2>/dev/null || true
     mv db/migrate/20210812210129_add_singleton_column.rb db/migrate/20111111214311_add_singleton_column.rb
     cp deploy/db/migrate/20240619115019_create_em_user_notifications.rb db/migrate/
     bundle exec rake db:initial_setup
     bundle exec rake canvas:compile_assets RAILS_ENV=production
     bundle exec rake db:migrate
     bundle exec rake brand_configs:generate_and_upload_all RAILS_ENV=production
     if test -f ./20210823222355_change_immersive_reader_allowed_on_to_on.rb; then
       mv ./20210823222355_change_immersive_reader_allowed_on_to_on.rb db/migrate/
     fi
   '
   ```

   If a step fails, inspect the error, fix the migration names for your checkout, and re-run from a clean DB if needed.

   If you **do not** need the singleton / immersive workaround, still copy the fork migration (if missing), then create and set up the DB:

   ```bash
   docker compose $CANVAS_COMPOSE run --rm web_new cp deploy/db/migrate/20240619115019_create_em_user_notifications.rb db/migrate/
   docker compose $CANVAS_COMPOSE run --rm web_new bundle exec rake db:create
   docker compose $CANVAS_COMPOSE run --rm web_new bundle exec rake db:initial_setup
   docker compose $CANVAS_COMPOSE run --rm web_new bundle exec rake db:migrate
   ```

   Always ensure **`deploy/db/migrate/20240619115019_create_em_user_notifications.rb`** is present under **`db/migrate/`** before migrating (fork extension).

### Option B — Restore a SQL dump

1. Start Postgres:

   ```bash
   docker compose $CANVAS_COMPOSE up -d postgres
   ```

2. Create the target database (name must match **`CANVAS_DATABASE_PRODUCTION`**).

3. Restore:

   ```bash
   cat /path/to/dump.sql | docker compose $CANVAS_COMPOSE exec -T postgres psql -U postgres -d canvas_production
   ```

Use `docker compose ps` if you need container names.

---

## 7. Start the application

```bash
docker compose $CANVAS_COMPOSE up
```

Or in the background: `up -d`.

Open **`http://localhost:<CANVAS_HTTP_PORT>`** (e.g. `http://localhost:3002`). The first request can take a minute or two while the app boots.

---

## 8. Compile assets (first time or after UI changes)

If you did **not** already run `canvas:compile_assets` during the Option A block above, run it **inside** `web_new`:

```bash
docker compose $CANVAS_COMPOSE exec web_new bundle exec rake canvas:compile_assets RAILS_ENV=production
```

Asset compilation is heavy (often **20–30+ minutes**). Use the same **`RAILS_ENV`** as in `.deploy.env.development` (the template often uses **`production`**).

**Tips**

- If you hit permission errors on the shared directory, fix ownership or permissions on **`SHARED_DIR`** on the host (prefer matching **`USER_ID`** / `chown` to the container user rather than `777`).
- If a step hangs without clear errors, stop with **Ctrl+C** and re-run (do not use **Ctrl+Z**, which only suspends the process).
- Faster builds: set **`COMPILE_ASSETS_STYLEGUIDE`** / **`COMPILE_ASSETS_API_DOCS`** in `.deploy.env.development` (see `deploy/.deploy.env.example`).

Other useful tasks:

```bash
docker compose $CANVAS_COMPOSE exec web_new bundle exec rake brand_configs:generate_and_upload_all RAILS_ENV=production
```

---

## 9. Restart after changes

```bash
docker compose $CANVAS_COMPOSE down
docker compose $CANVAS_COMPOSE up
```

---

## 10. `docker compose` vs `docker-compose`

Use either the **V2 plugin** (`docker compose`) or the **legacy** binary (`docker-compose`) consistently.

---

## 11. Logger `NameError` on recent macOS / Ruby

If you see:

`uninitialized constant ActiveSupport::LoggerThreadSafeLevel::Logger (NameError)`

add **`require "logger"`** before ActiveSupport loads in the affected entrypoints, for example:

- `config/boot.rb` — alongside existing requires.
- `script/delayed_job` — after `require "bundler/setup"`.

---

## 12. New instance: CDN / S3 (optional)

Only if you intentionally enable CDN and push assets to S3:

```bash
docker compose $CANVAS_COMPOSE exec web_new bundle exec rake brand_configs:generate_and_upload_all RAILS_ENV=production
```

Then fix ownership/permissions on shared data and `public/dist` as required.

From a Rails console, when your deployment uses S3 CDN push:

```ruby
Canvas::Cdn.push_to_s3!(verbose: ENV["VERBOSE"] == "1")
```

Verify **Settings** for CDN and related flags in your environment; do not enable features you do not use.

---

## Quick checklist

- [ ] Docker / Compose installed  
- [ ] `cp deploy/.deploy.env.example .deploy.env.development` and edit **`SHARED_DIR`**, **`ENCRYPTION_KEY`**, DB names, **`CANVAS_HTTP_PORT`**, **`USER_ID`** (Linux)  
- [ ] `mkdir -p docker-compose/pg_data`  
- [ ] `SHARED_DIR` prepared; `deploy/create_shared_folders.sh` run from the correct parent directory  
- [ ] `sh deploy/deploy_init.sh` from repo root  
- [ ] `docker compose $CANVAS_COMPOSE build`  
- [ ] Database created / restored; migration workaround and **`deploy/db/migrate/...em_user_notifications...`** copied if needed  
- [ ] `docker compose $CANVAS_COMPOSE up`  
- [ ] `canvas:compile_assets` (and brand configs if needed) inside **`web_new`**  
