# Hermes Agent Home Assistant Add-on / 插件目录说明

[中文说明](#中文说明) | [English Overview](#english-overview)

---

## 中文说明

本目录包含适用于 Home Assistant 的 Hermes Agent 加载项定义。

### 目录与文件清单
- **`config.yaml`**：插件元数据、选项配置架构（Schema）、端口映射（`9119/tcp` 与 `8642/tcp`）及 Ingress 声明。
- **`Dockerfile`**：构建精简容器镜像，安装 `nginx` 与真实 `tini`（清理上游 `tini-shim` 后作为 PID 1 进程回收器），预装固定版本的官方 `homeassistant` 插件（`v2.0.4`）并在构建期应用补丁。
- **`run.sh`**：容器启动主编排脚本，负责配置渲染、权限初始化、安全降权、对用户目录中的 `homeassistant` 插件补丁校验、动态渲染 `/tmp/nginx.conf`（注入每实例随机生成的 Session Token）、启动 Dashboard（`127.0.0.1:9120`）、`nginx` 与网关主进程。
- **`rootfs/etc/nginx/nginx.conf`**：双端口反向代理模板（`8099` 供 HA Ingress 使用，含 `/health -> /api/status` 探针与 `X-Frame-Options` 剥离；`9119` 供局域网直连），启动时动态注入 `X-Hermes-Session-Token` 与 `X-Forwarded-Prefix`，并重写 `Host`/`Origin` 放行 WebSocket。
- **`scripts/`**：构建时与运行时辅助工具（`configure.py` 等）。
- **`patches/`**：针对 HA Supervisor WebSocket 路径（`ha_ws_url.py`）、Ingress iframe PTY 鉴权（`pty_auth_bypass.py`）与前端路由/动态 chunk 前缀（`ingress_chunk_path.py`）的兼容补丁。

---

## English Overview

This folder contains the Home Assistant add-on implementation for Hermes Agent.

### Files and Directory Layout
- **`config.yaml`**: Add-on metadata, schema options, port declarations (`9119/tcp` and `8642/tcp`), and Ingress specification.
- **`Dockerfile`**: Lightweight container build installing `nginx` and real `tini` (removing upstream `tini-shim` for PID 1 reaping), baking the pinned official `homeassistant` plugin (`v2.0.4`), and applying patches at build time.
- **`run.sh`**: Primary entrypoint orchestrating configuration rendering, runtime dir initialization, privilege drop, `homeassistant` plugin patching, dynamic `/tmp/nginx.conf` rendering (injecting the per-install random session token), Dashboard (`127.0.0.1:9120`), `nginx`, and gateway launch.
- **`rootfs/etc/nginx/nginx.conf`**: Dual-port reverse proxy template (`8099` for HA Ingress with `/health -> /api/status` watchdog probe and `X-Frame-Options` hiding; `9119` for LAN direct access) injecting `X-Hermes-Session-Token` at boot and forwarding `X-Forwarded-Prefix` with WebSocket Origin rewriting.
- **`scripts/`**: Build-time and runtime automation utilities (`configure.py`).
- **`patches/`**: Compatibility patches for HA Supervisor WebSocket routing (`ha_ws_url.py`), Ingress iframe PTY auth (`pty_auth_bypass.py`), and frontend chunk/history routing (`ingress_chunk_path.py`).
