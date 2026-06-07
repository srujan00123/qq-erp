ARG FRAPPE_BRANCH=develop

FROM frappe/build:${FRAPPE_BRANCH} AS builder

ARG FRAPPE_BRANCH=develop
ARG FRAPPE_PATH=https://github.com/frappe/frappe
ARG CACHE_BUST=0

USER frappe

ENV NODE_OPTIONS="--max-old-space-size=2048"

RUN --mount=type=secret,id=apps_json,target=/opt/frappe/apps.json,uid=1000,gid=1000 \
    --mount=type=secret,id=github_token,uid=1000,gid=1000 \
    --mount=type=cache,target=/home/frappe/.cache,uid=1000,gid=1000,sharing=locked \
    --mount=type=cache,target=/home/frappe/.npm,uid=1000,gid=1000,sharing=locked \
    --mount=type=cache,target=/home/frappe/.yarn,uid=1000,gid=1000,sharing=locked \
  echo "cache_bust=${CACHE_BUST}" && \
  if [ -s /run/secrets/github_token ]; then \
    TOKEN=$(cat /run/secrets/github_token) && \
    git config --global "url.https://x-access-token:${TOKEN}@github.com/.insteadOf" "https://github.com/" && \
    echo "Configured git to use token for github.com clones"; \
  fi && \
  export APP_INSTALL_ARGS="" && \
  if [ -f /opt/frappe/apps.json ] && [ -s /opt/frappe/apps.json ]; then \
    export APP_INSTALL_ARGS="--apps_path=/opt/frappe/apps.json"; \
  fi && \
  bench init ${APP_INSTALL_ARGS}\
    --frappe-branch=${FRAPPE_BRANCH} \
    --frappe-path=${FRAPPE_PATH} \
    --no-procfile \
    --no-backups \
    --skip-redis-config-generation \
    /home/frappe/frappe-bench && \
  cd /home/frappe/frappe-bench && \
  echo '{"socketio_port": 9000, "webserver_port": 8000, "redis_queue": "redis://redis-queue:11311", "redis_cache": "redis://redis-cache:13311"}' > sites/common_site_config.json && \
  find apps -mindepth 1 -path "*/.git" | xargs rm -fr && \
  rm -f /home/frappe/.gitconfig

FROM frappe/base:${FRAPPE_BRANCH} AS backend

# nginx template (no custom domain map yet — single-site deploy).
COPY nginx/frappe.conf.template /templates/nginx/frappe.conf.template

# Single-site: route every Host to the configured site.
ENV FRAPPE_SITE_NAME_HEADER="qq.commitx.in"

USER frappe

COPY --from=builder --chown=frappe:frappe /home/frappe/frappe-bench /home/frappe/frappe-bench

WORKDIR /home/frappe/frappe-bench

# Move bench-built JS/CSS assets out of `sites/` so the persistent `sites`
# volume can't shadow them. The entrypoint re-symlinks sites/assets ->
# /home/frappe/frappe-bench/assets at container start, guaranteeing every
# deploy serves the bundles baked into the current image.
RUN cp -r /home/frappe/frappe-bench/sites/assets /home/frappe/frappe-bench/assets && \
  rm -rf /home/frappe/frappe-bench/sites/assets

VOLUME [ \
  "/home/frappe/frappe-bench/sites", \
  "/home/frappe/frappe-bench/logs" \
]

# Entrypoint: re-link fresh assets into the sites volume.
# Start: boot gunicorn with GUNICORN_* env-driven tuning.
USER root
COPY --chmod=755 scripts/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY --chmod=755 scripts/start.sh /usr/local/bin/start.sh
USER frappe

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["/usr/local/bin/start.sh"]
