# qq-erp

Coolify deploy wrapper for the qcorpus license server + ops console.

Serves `qq.commitx.in`, a Frappe site that runs the `qcorpus_app`
custom Frappe app — the license server + corpus operations console
that replaces the standalone FastAPI `license_server/` shipped earlier
in `question_corpus/`.

Mirrors the saankya-erp pattern: image-once, deploy-many. Push to
`main` → GH Actions builds `linux/amd64` → pushes to GHCR → POSTs the
Coolify deploy webhook.

## Layout

```
Dockerfile                   2-stage bench-init image (frappe/build → frappe/base)
apps.json                    apps bench installs into the image
sites.json                   sites create-site provisions (baked default)
docker-compose.coolify.yml   8 Frappe services + MariaDB + Redis cache/queue
nginx/frappe.conf.template   nginx template upstream `frontend` uses
scripts/entrypoint.sh        re-symlinks sites/assets at container start
scripts/start.sh             gunicorn boot script (reads GUNICORN_* env)
.github/workflows/deploy.yml CI: build → ghcr.io push → Coolify webhook
build.sh                     local manual build (mirrors CI)
.env.example                 env vars to set in Coolify
```

## Required Coolify env vars

See `.env.example` for the full list. The non-obvious ones:

- `SITES_JSON_BASE64` — base64 of `sites.json`. `build.sh` prints it. If unset, the image's baked `sites.json` is used.
- `SERVICE_PASSWORD_DB` / `SERVICE_PASSWORD_ADMIN` — Coolify can auto-generate.
- `ADMIN_PASSWORD_1` — per-site admin password (matches sites.json index). Falls back to `SERVICE_PASSWORD_ADMIN`.
- `MIGRATE_SITES` — set to `false` to skip `bench migrate` on a deploy (emergency rollout).

## Required GitHub secrets

- `APPS_PRIVATE_TOKEN` — PAT with `repo` scope; lets the builder clone any private apps listed in `apps.json`.
- `COOLIFY_WEBHOOK_URL`, `COOLIFY_TOKEN` — Coolify deploy trigger.

## Local build

```
./build.sh                # local, --load
PUSH=true ./build.sh      # push to ghcr.io
```

`build.sh` prints `SITES_JSON_BASE64` ready to paste into Coolify.

## Apps

Today (M1):

```
frappe/frappe @ develop
```

M2 adds `srujan00123/qcorpus_app @ develop` once the app skeleton lands.

See the parent plan: `~/.claude/plans/side-bar-works-now-purring-pumpkin.md`.