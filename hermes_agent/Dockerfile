ARG BUILD_VERSION="2026.12.9.0"
ARG BUILD_FROM="nousresearch/hermes-agent:v1.0.0"

FROM ${BUILD_FROM}

ARG BUILD_FROM
ARG BUILD_VERSION
ARG BUILD_ARCH

USER root

RUN printf '[Dockerfile] BUILD_FROM=%s  BUILD_ARCH=%s  HOST_ARCH=%s\n' \
      "${BUILD_FROM}" "${BUILD_ARCH}" "$(uname -m)"

ENV HERMES_INSTALL_DIR=/opt/hermes
ENV HERMES_STATE_ROOT=/config
ENV HERMES_WRITE_SAFE_ROOT=/config
ENV HERMES_HOME=/config/.hermes
ENV HOME=/config
ENV PATH=/opt/hermes/.venv/bin:$PATH
ENV HERMES_PANEL_HOST=127.0.0.1
ENV HERMES_PANEL_PORT=9120

LABEL \
  io.hass.version="${BUILD_VERSION}" \
  io.hass.type="app" \
  io.hass.name="Hermes Agent" \
  io.hass.description="Home Assistant app for Hermes Agent — nginx Ingress proxy + direct LAN access." \
  io.hass.url="https://github.com/sunboss/hermes-agent-ha-addon" \
  io.hass.arch="aarch64|amd64"

# 安装 nginx 与真实 tini（清理上游 tini-shim 后安装，tini 作为 PID 1 自动回收孤儿/僵尸进程）
RUN rm -f /usr/bin/tini && \
    apt-get update && apt-get install -y --no-install-recommends nginx tini && \
    rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    mkdir -p /etc/profile.d; \
    printf '%s\n' \
      '# Added by hermes-agent-ha-addon' \
      'export HERMES_STATE_ROOT=/config' \
      'export HERMES_HOME=/config/.hermes' \
      'export HOME=/config' \
      'export HERMES_INSTALL_DIR=/opt/hermes' \
      'case ":$PATH:" in' \
      '  *":/opt/hermes/.venv/bin:"*) ;;' \
      '  *) export PATH="/opt/hermes/.venv/bin:$PATH" ;;' \
      'esac' \
      >/etc/profile.d/hermes.sh; \
    chmod 644 /etc/profile.d/hermes.sh

# 预装固定版本的官方 homeassistant 插件（v2.0.4），避免运行期联网拉取不稳定
ARG HA_PLUGIN_SHA="f814c83d070944b376f16b20379867d64cef3d4b"
RUN set -eu; \
    curl -fsSL --retry 5 --retry-all-errors --connect-timeout 15 --max-time 120 "https://github.com/NousResearch/hermes-official-plugins/archive/${HA_PLUGIN_SHA}.tar.gz" -o /tmp/ha-plugins.tar.gz && \
    mkdir -p /opt/hermes/plugins/homeassistant && \
    tar -xzf /tmp/ha-plugins.tar.gz -C /opt/hermes/plugins/homeassistant --strip-components=2 "hermes-official-plugins-${HA_PLUGIN_SHA}/homeassistant" && \
    rm -f /tmp/ha-plugins.tar.gz

# 拷贝精简后的辅助脚本与补丁
COPY --chmod=0755 scripts/ /opt/hermes-ha-scripts/
COPY patches/ /opt/hermes-ha-patches/

# 在镜像构建期直接应用全部补丁
RUN /opt/hermes/.venv/bin/python3 /opt/hermes-ha-patches/ha_ws_url.py
RUN /opt/hermes/.venv/bin/python3 /opt/hermes-ha-patches/pty_auth_bypass.py
RUN /opt/hermes/.venv/bin/python3 /opt/hermes-ha-patches/ingress_chunk_path.py

# 拷贝 nginx 与启动脚本
COPY rootfs/etc/nginx/nginx.conf /etc/nginx/nginx.conf
COPY --chmod=0755 run.sh /run.sh

ENTRYPOINT ["/usr/bin/tini", "--", "/run.sh"]
