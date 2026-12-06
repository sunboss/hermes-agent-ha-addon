#!/usr/bin/env bash
# Hermes Agent add-on entrypoint.
#
# Layout:
#   /config                  — addon_config:rw mount
#                              host: /addon_configs/<slug>_hermes_agent/
#   /config/.hermes          — HERMES_HOME (sessions, config.yaml, memories, skills...)
#   /opt/hermes              — upstream install (HERMES_INSTALL_DIR)
#   /opt/hermes-ha-scripts   — runtime configuration scripts
#   /opt/hermes-ha-patches   — Ingress / PTY / WebSocket patches
#
# Architecture:
#   tini (PID 1)
#     ├─> nginx (port 8099 Ingress + port 9119 LAN)
#     ├─> hermes dashboard (127.0.0.1:9120)
#     └─> hermes gateway (foreground)

set -euo pipefail

export CONFIG_PATH=/data/options.json
export ADDON_STATE_ROOT=/config
export HERMES_WRITE_SAFE_ROOT="${ADDON_STATE_ROOT}"
export HERMES_HOME="${ADDON_STATE_ROOT}/.hermes"
export HOME="${ADDON_STATE_ROOT}"
export HERMES_INSTALL_DIR=/opt/hermes
export HERMES_PYTHON="${HERMES_INSTALL_DIR}/.venv/bin/python"
export PATH="${HERMES_INSTALL_DIR}/.venv/bin:${PATH}"
export HERMES_PANEL_HOST=127.0.0.1
export HERMES_PANEL_PORT=9120

mkdir -p /data "${ADDON_STATE_ROOT}" "${HERMES_HOME}"

# ── 权限降级（root → hermes user）────────────────────────────────────────
if [ "$(id -u)" = "0" ] && [ "${HERMES_ADDON_PRIVILEGE_DROPPED:-}" != "1" ]; then
  "${HERMES_PYTHON}" /opt/hermes-ha-scripts/configure.py
  "${HERMES_PYTHON}" /opt/hermes-ha-patches/pty_auth_bypass.py || true
  "${HERMES_PYTHON}" /opt/hermes-ha-patches/ingress_chunk_path.py || true

  mkdir -p /tmp/hermes-runtime && chmod 0700 /tmp/hermes-runtime
  chown -R hermes:hermes "${ADDON_STATE_ROOT}" /tmp/hermes-runtime /tmp/nginx_* 2>/dev/null || \
    echo "[run.sh] WARNING: chown failed; continuing" >&2

  export HERMES_ADDON_PRIVILEGE_DROPPED=1
  export HERMES_ADDON_CONFIGURED=1
  echo "[run.sh] Dropping root privileges to hermes (HERMES_HOME=${HERMES_HOME})..."
  if command -v gosu >/dev/null 2>&1; then
    exec gosu hermes "$0" "$@"
  fi
  for candidate in /command/s6-setuidgid /usr/bin/s6-setuidgid /bin/s6-setuidgid; do
    if [ -x "${candidate}" ]; then
      exec "${candidate}" hermes "$0" "$@"
    fi
  done
  echo "[run.sh] ERROR: gosu or s6-setuidgid not found." >&2
  exit 1
fi

# ── 非 root 启动兜底检查 ──────────────────────────────────────────────────
if [ "${HERMES_ADDON_CONFIGURED:-}" != "1" ]; then
  "${HERMES_PYTHON}" /opt/hermes-ha-scripts/configure.py
fi

set -a
. "${HERMES_HOME}/.env"
set +a
unset MESSAGING_CWD

if [ -z "${HERMES_DASHBOARD_SESSION_TOKEN:-}" ]; then
  echo "[run.sh] ERROR: HERMES_DASHBOARD_SESSION_TOKEN missing after configure.py" >&2
  exit 1
fi

# ── 启动 hermes dashboard（127.0.0.1:9120）────────────────────────────────
echo "[run.sh] Starting hermes dashboard on 127.0.0.1:9120..."
hermes dashboard \
  --host 127.0.0.1 \
  --port 9120 \
  --no-open &
DASH_PID=$!
sleep 1
if ! kill -0 "${DASH_PID}" 2>/dev/null; then
  echo "[run.sh] WARNING: hermes dashboard exited immediately" >&2
else
  echo "[run.sh] hermes dashboard started (PID ${DASH_PID})"
fi

# ── 渲染动态 nginx 配置并启动（Ingress 8099 + LAN 9119）──────────────────
echo "[run.sh] Rendering /tmp/nginx.conf and starting nginx (Ingress :8099, LAN :9119)..."
mkdir -p /tmp/nginx_client_body /tmp/nginx_proxy_temp /tmp/nginx_fastcgi_temp /tmp/nginx_uwsgi_temp /tmp/nginx_scgi_temp 2>/dev/null || true
touch /tmp/nginx_error.log 2>/dev/null || true
"${HERMES_PYTHON}" - <<'PY'
import os
from pathlib import Path

src = Path("/etc/nginx/nginx.conf").read_text(encoding="utf-8")
rendered = src.replace("__HERMES_SESSION_TOKEN__", os.environ["HERMES_DASHBOARD_SESSION_TOKEN"])
out = Path("/tmp/nginx.conf")
out.write_text(rendered, encoding="utf-8")
out.chmod(0o600)
PY
nginx -c /tmp/nginx.conf &
NGINX_PID=$!
sleep 0.5
if ! kill -0 "${NGINX_PID}" 2>/dev/null; then
  echo "[run.sh] ERROR: nginx failed to start; error log:" >&2
  cat /tmp/nginx_error.log >&2 || true
else
  echo "[run.sh] nginx started (PID ${NGINX_PID})"
  tail -F /tmp/nginx_error.log &
fi

# ── 增量同步内置技能库（保留用户自定义技能）──────────────────────────────
if [ -f "${HERMES_INSTALL_DIR}/tools/skills_sync.py" ]; then
  "${HERMES_PYTHON}" "${HERMES_INSTALL_DIR}/tools/skills_sync.py" || true
fi

# ── 确保预装并已修补的官方 homeassistant 插件落盘到 HERMES_HOME/plugins/ ───────
if [ -d "${HERMES_INSTALL_DIR}/plugins/homeassistant" ] && [ ! -f "${HERMES_HOME}/plugins/homeassistant/adapter.py" ]; then
  mkdir -p "${HERMES_HOME}/plugins"
  cp -a "${HERMES_INSTALL_DIR}/plugins/homeassistant" "${HERMES_HOME}/plugins/homeassistant"
fi

# ── 为用户目录中可能安装的 homeassistant 插件打上 Supervisor WS 补丁 ─────────
"${HERMES_PYTHON}" /opt/hermes-ha-patches/ha_ws_url.py || true

# ── 启动 hermes gateway（前台运行）──────────────────────────────────────
echo "[run.sh] Starting Hermes Agent gateway (HERMES_HOME=${HERMES_HOME})..."
exec hermes gateway run
