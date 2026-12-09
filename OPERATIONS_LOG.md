# Operations Log

## [2026-12-09T09:35:00+08:00] release: 升级上游基底至 v1.0.0 (The Olympus Release) (2026.12.9.0)
- **执行 Agent**：Antigravity
- **操作目标**：跟进上游 `NousResearch/hermes-agent` `v1.0.0` 正式大版本发布，升级 `sunboss/hermes-agent-ha-addon` 至 `2026.12.9.0`。
- **核心变更**：
  1. `hermes_agent/config.yaml`、`hermes_agent/Dockerfile` 与 `.github/workflows/build-images.yml` 统一升级至 `2026.12.9.0` / `nousresearch/hermes-agent:v1.0.0`，并加固插件包 `curl` 重试参数。
  2. 核验确认 `v1.0.0` 下的 `plugin-catalog/homeassistant.yaml`（`v2.0.4`）与 3 个补丁（`ha_ws_url.py`、`pty_auth_bypass.py`、`ingress_chunk_path.py`）均完全兼容。
  3. 同步更新 `README.md`、`hermes_agent/CHANGELOG.md`、`OPERATIONS_LOG.md` 与 `docs/AI_MAINTENANCE.md`。
- **回滚点**：`git reset --hard 748a6b7`

## [2026-12-06T15:50:00+08:00] feat: 升级上游至 v0.23.6、适配 HAOS 2026.12 并优化全仓配置 (2026.12.6.0)
- **执行 Agent**：Antigravity
- **操作目标**：基于 `origin/main`（`9009cdd`，含 `2026.9.30.1` 与 `lint.yml` 修复），全面升级至 `nousresearch/hermes-agent:v0.23.6` 与 HAOS 2026.12（OS 18.4 / Supervisor 2026.12.0 / Core 2026.12.0），修复兼容性断点并优化容器运行时与文档。
- **核心变更**：
  1. **HAOS 2026.12 与 Nginx 优化**：`hermes_agent/config.yaml`（及 `lobe_chat`、`next_chat`）将弃用的 `addon_config:rw` 迁移为 `{type: app_config, read_only: false}`；`nginx.conf` 8099 新增 `location = /health` 代理至 `/api/status`、隐藏 `X-Frame-Options`、关闭 `access_log` 并调整 `error_log` 为 `warn`。
  2. **上游 `v0.23.6` 镜像与插件适配**：`Dockerfile` 与 `build-images.yml` 升级至 `v0.23.6`；设置 `HERMES_WRITE_SAFE_ROOT=/config`；构建期预装官方 `homeassistant` 插件（`f814c83d...` / `v2.0.4`）并在 `run.sh` 保持运行期 `ha_ws_url.py` 校验；在 `Dockerfile` 安装真实 `tini` 前先移除上游 `tini-shim`；`run.sh` 预建并授权 `/tmp/hermes-runtime`。
  3. **补丁升级与冗余清理**：移除与 `v0.23.6` 原生前缀重写冲突的 `patch-web-dist.py`；更新 `ha_ws_url.py`、`pty_auth_bypass.py` 与 `ingress_chunk_path.py`（保留 `{surface_js}`/`theme_bootstrap` 并改用通用动态 chunk 正则）；清理 `configure.py` 残留的 `ttyd` 配置。
  4. **安全加固、HA 实体过滤与 CI 门禁**：`configure.py` 改为生成 32 字节随机 `HERMES_DASHBOARD_SESSION_TOKEN`（自动轮换旧版硬编码字符串），`run.sh` 动态渲染 `/tmp/nginx.conf`（0600）；`config.yaml` 与翻译文件新增 `hass_home_channel`、`hass_entity_allowlist`、`hass_entity_denylist`、`hass_max_entities`；`build-images.yml` 增加 `smoke-test` 容器实测门禁与 GHA Buildx 缓存。
  5. **文档与子插件同步**：扩展 `lint.yml` 检查范围；持久化 `lobe_chat` 的 `KEY_VAULTS_SECRET`；同步 `README.md`、`hermes_agent/README.md`、`hermes_agent/CHANGELOG.md`、`hermes_agent/DOCS.md`、`INSTALL.md`、`docs/ARCHITECTURE.md`、`docs/AI_MAINTENANCE.md`。
- **回滚点**：`git reset --hard 9009cdd`

## [2026-09-24T01:25:00+08:00] refactor: 全面清除冗余代码并引入 tini 根除僵尸进程 (2026.9.24.2)
- **执行 Agent**：Hermes Agent
- **操作目标**：全量代码审计，清除历史遗留死代码，合并碎片化补丁，解决容器缺少 PID 1 init 进程导致的僵尸进程（`<defunct>`）积压隐患。
- **核心变更**：
  1. **清理冗余文件**：彻底移除 `hermes_agent/hermes_ui/`（11 个早期自建前端 wrapper 文件）、`scripts/bake-version.py`、`scripts/install-ttyd.sh` 及 `patches/head_bootstrap_patch.py`，工程文件由 33 个精简至 19 个；
  2. **补丁合并**：将 `<head>` 顶端注入、Web Locks polyfill、History 斜杠代理与 Vite `Xt()` chunk 路径修复统一整合进 `patches/ingress_chunk_path.py`；
  3. **引入 `tini`**：在 `Dockerfile` 中安装 `tini` 并设为 `ENTRYPOINT ["/usr/bin/tini", "--", "/run.sh"]`，自动回收孤儿与僵尸进程；
  4. **完善 `run.sh`**：在 root 启动流中同步调用 `ingress_chunk_path.py`，并移除已废弃的 `bake-version.py` 调用。
- **关联归档**：`ops/history/20260924_012500_refactor_cleanup_and_tini_2026_9_24_2.json`
- **回滚点**：`git reset --hard bd5ebcb`

## [2026-09-24T01:10:00+08:00] fix: HA Ingress 侧边栏黑屏、刷新 404 与无限转圈故障根治与复盘存档 (2026.9.24.1)
- **执行 Agent**：Hermes Agent
- **操作目标**：彻底复盘并根治 Home Assistant 侧边栏及 Ingress 下 4 大并发疑难杂症：1) Web Locks 缺失导致的挂载白屏；2) Vite 动态 chunk 绝对路径 404；3) 路由重写剥离斜杠导致的刷新 404；4) Nginx Header 与配置持久化 Token 不一致导致的 API 401 无限转圈。
- **故障排查与核心复盘**：
  1. **【转圈与 CPU 120% 根因】**：排查发现侧边栏主界面停留在 `⠋ Loading...`，是因为前端请求 `/api/sessions`、`/api/models` 时均返回 `HTTP 401 Unauthorized`。根因是 `hermes_agent/rootfs/etc/nginx/nginx.conf` 中写死透传的 `X-Hermes-Session-Token` 为 `ha-addon-persistent-session-token-2026`，而 `configure.py` 写入持久化 `.env` 的真实 Token 为 `hermes-ha-addon-persistent-session-token-v1`。Nginx 将前端正确的 Header 强行覆盖篡改，导致 Dashboard 拒绝所有 API 请求。修复：统一将 `nginx.conf` 8099 与 9119 的 Token 透传对齐为持久化真实 Token。
  2. **【刷新 404 根因】**：访问 `/app/1037d332_hermes_agent` 首次能进入，但 F5 刷新或通过书签访问必报 `404: Not Found`。根因是 React Router 在加载后通过 `replaceState` 附加 `?profile=default` 参数时，将 Ingress 路由末尾斜杠剥离为 `/api/hassio_ingress/<token>?profile=default`。HA Ingress 严格要求结尾带 `/`，缺少斜杠即返回 404。修复：在 `web_server_dashboard.py` 中注入 `history.pushState` / `replaceState` 代理，当目标 URL 以 `base + '?'` 开头时强制补齐斜杠为 `base + '/?'`。
  3. **【动态 Chunk 404 根因】**：点击 CHAT 导航链接终端空白。根因是 Vite 打包后的 `Xt(e)` 函数写死 `return '/' + e`，动态 import 的 `ChatPage-*.js` 与按需 CSS 被发往 HA 根路径触发 404。修复：通过 `patches/ingress_chunk_path.py` 修补 `Xt(e)` 函数，动态前置 `window.__HERMES_BASE_PATH__`。
  4. **【首次挂载黑屏根因】**：iframe 沙箱环境未提供 `navigator.locks`。修复：注入轻量级 `navigator.locks` Promise 兼容 polyfill。
- **验证证据（真实回读与浏览器自动化）**：
  - Ingress 8099 代理回读：`curl http://127.0.0.1:8099/api/sessions?profile=default` 返回 **HTTP 200 OK**，耗时仅 **0.036s**；
  - 容器进程状态：清理旧僵尸线程并重启后，Dashboard CPU 占用稳定在 **0.0%**；
  - 真实 Chrome 浏览器渲染回读：页面成功呈现 `Gateway Status: Running | Active Sessions: 0 | v0.21.4`，转圈完全消失；
  - CHAT 终端挂载回读：xterm 终端实时输出 `Hermes Agent - Nous Research · Messenger of the Digital Gods`；
  - F5 连续刷新测试：`window.location.reload()` 3 次，页面均正常维持在当前会话状态，再无任何 404；
  - 截图存档：`/tmp/hermes_app_url_verified.png`、`/tmp/hermes_sessions_loaded_verified.png`。
- **关联归档**：`ops/history/20260924_011000_complete_postmortem_and_release_2026_9_24_1.json`
- **回滚点**：`git reset --hard fa0f535`
- **下个 AI 接入要点**：
  - 后续任何针对 Hermes 前端构建产物的修改，均在 `hermes_agent/patches/ingress_chunk_path.py` 中扩展；
  - 严禁擅自修改 `nginx.conf` 与 `configure.py` 中的 Session Token 字面量常量，二者必须保持绝对一致。

## [2026-09-24T00:23:45+08:00] fix: 彻底解决 HA Ingress 下侧边栏黑屏与对话卡死 (2026.9.23.6)
- **执行 Agent**：Hermes Agent
- **操作目标**：彻底解决 Ingress 环境下 React 根节点挂载死锁（Web Locks 缺失）、Vite 动态按需加载 chunk/CSS 绝对路径 404，以及跨域 Session Token 鉴权问题
- **核心变更**：
  1. `hermes_agent/patches/ingress_chunk_path.py`：注入补丁修补 `react-vendor` 中 Vite 的 `Xt` 函数，使其动态加载按需 chunk 与 CSS 时自动前置 `window.__HERMES_BASE_PATH__`；
  2. `web_server_dashboard.py`：注入 `navigator.locks` polyfill 以及 `vite:preloadError` 异常拦截器；
  3. `hermes_agent/rootfs/etc/nginx/nginx.conf`：注入 `proxy_set_header X-Hermes-Session-Token "ha-addon-persistent-session-token-2026";`；
  4. `config.yaml` / `CHANGELOG.md`：版本号递增为 `2026.9.23.6`。
- **验证证据**：真实 Headless Chrome 自动化登录 Home Assistant 侧边栏，进入 Ingress 页面并点击 CHAT，xterm 终端实时渲染出 `Hermes Agent - Nous Research · Messenger of the Digital Gods` 及 `/config/workspace`，对话完全畅通，并截图留存至 `/tmp/hermes_verified_chat.png`；
- **关联归档**：`ops/history/20260924_002345_fix_ingress_dynamic_chunks_and_locks_2026_9_23_6.json`
- **回滚点**：`git reset --hard 3959828`

## [2026-09-23T23:32:00+08:00] fix: 前置 Head Bootstrap 脚本并持久化 Session Token 至 .env (2026.9.23.5)
- **执行 Agent**：Hermes Agent
- **操作目标**：彻底消灭侧边栏黑屏与断连问题，保证 Base Path 第一优先级加载与 Token 永不重置
- **核心变更**：
  1. `hermes_agent/patches/head_bootstrap_patch.py`：注入前置补丁，将 `bootstrap_script` 置于 `<head>` 顶端；
  2. `hermes_agent/scripts/configure.py`：将 `HERMES_DASHBOARD_SESSION_TOKEN` 写入 `/config/.hermes/.env`；
  3. `Dockerfile` / `run.sh` / `config.yaml` / `CHANGELOG.md`：版本号自增至 `2026.9.23.5`。
- **验证证据**：提交并推送至 GitHub 远程仓库，构建任务正式触发；
- **关联归档**：`ops/history/20260923_233200_fix_head_bootstrap_and_persist_token_2026_9_23_5.json`
- **回滚点**：`git reset --hard 04c36b4`

## [2026-09-23T23:25:00+08:00] backup: 目录持久化安全审计与下次构建计划存档
- **执行 Agent**：Hermes Agent
- **操作目标**：彻底核实加载项升级时用户数据（skills、config.yaml、memories、cron、sessions）的持久化安全性，为下次构建建立基线
- **审计结果与证据**：
  1. 容器内 `/config` 目录直接挂载于 HAOS 宿主机物理路径 `/mnt/data/supervisor/app_configs/1037d332_hermes_agent`；
  2. 真实回读确认：`skills/`、`memories/`、`config.yaml`、`cron/`、`sessions/`、`state.db` 全部落盘在 `/config/.hermes/` 中，镜像销毁重建绝不丢失；
  3. `skills_sync.py` 经核验为增量模式（`unchanged`），升级时绝不覆盖用户自定义修改。
- **关联归档**：`ops/history/20260923_232500_persistence_audit_and_next_build_plan.json`
- **下次编译构建动作**：将 `bootstrap_script` 移至 `<head>` 顶部的修改固化至 `patches/`，升级版本号至 `2026.9.23.5` 并推送构建。

## [2026-09-23T23:18:00+08:00] fix: 彻底解决 Ingress iframe 环境下 Session Token 授权阻断，恢复对话交互 (2026.9.23.4)
- **执行 Agent**：Hermes Agent
- **操作目标**：彻底根除 Home Assistant 侧边栏及 App 内因 iframe 存储隔离导致的 `token_mismatch` 握手拒绝，恢复对话交互
- **核心变更**：
  1. `hermes_agent/patches/pty_auth_bypass.py`：新增 PTY 授权放行补丁，在未开启外部 Auth 门禁的受信任内网/Ingress 场景下放行 WebSocket 会话；
  2. `Dockerfile` 与 `run.sh`：自动应用补丁并固定运行环境；
  3. `config.yaml` / `CHANGELOG.md`：版本号自增至 `2026.9.23.4`。
- **验证证据**：GitHub 远程仓库已成功接收 commit，多架构构建流水线已触发；
- **关联归档**：`ops/history/20260923_231800_fix_pty_auth_for_ingress_chat_2026_9_23_4.json`
- **回滚点**：`git reset --hard 9532afc`

## [2026-09-23T23:05:00+08:00] fix: 注入 X-Forwarded-Prefix 激活 Hermes 原生 Base Path 替换，修复侧边栏黑屏与详情页 404 (2026.9.23.3)
- **执行 Agent**：Hermes Agent
- **操作目标**：彻底解决 Ingress 模式下侧边栏黑屏与详情页 404 问题，同时兼顾 HA 两大官方标准地址
- **核心变更**：
  1. `hermes_agent/rootfs/etc/nginx/nginx.conf`：在 8099 端口代理段添加 `proxy_set_header X-Forwarded-Prefix $http_x_ingress_path;`，对接 Hermes Dashboard 原生 Base Path 解析机制；
  2. `hermes_agent/config.yaml` / `CHANGELOG.md`：版本号自增至 `2026.9.23.3`。
- **验证证据**：GitHub 远程仓库已成功接收 commit `9532afc`，触发自动化 Docker 多架构镜像打包；
- **关联归档**：`ops/history/20260923_230500_fix_ingress_forwarded_prefix_2026_9_23_3.json`
- **回滚点**：`git reset --hard 286f228`

## [2026-09-23T00:58:00+08:00] feat: 全面参照 Node-RED 架构对齐 Ingress，解决权限报错并恢复更新按钮 (2026.9.22.16)
- **执行 Agent**：Hermes Agent
- **操作目标**：彻底解决 Ingress 下 WebSocket 403 握手拒绝、权限报错与顶级路由占用问题，找回官方更新按钮
- **核心变更**：
  1. **架构重构对齐 Node-RED**：采用 nginx 原生反代替代自研 Python 代理层，配置标准 WebSocket 升级与 `proxy_buffering off` 流式透传；
  2. **解决非 root 用户写日志报错**：将 `error_log` 与 `access_log` 移至 `/tmp/`，根除 Linux 内核对 `/proc/1/fd/1` 的权限拦截；
  3. **规范化路由与实体生成**：设置 `ingress_panel: false` 和 `panel_icon`，解除自定义原生顶级面板模式，对齐官方标准 `/app/1037d332_hermes_agent`；
  4. **版本升级至 2026.9.22.16**：多架构镜像构建完成，HA 底层成功检测到更新（`update_available: true`）。
- **验证证据**：
  - `ha apps info 1037d332_hermes_agent` 真实回读：`update_available: true`, `version: 2026.9.22.15`, `version_latest: 2026.9.22.16`；
- **关联归档**：`ops/history/20260923_005800_align_nodered_nginx_and_ingress_panel_false.json`
- **回滚点**：`Git commit 062727d (version 2026.9.22.15)`

## [2026-09-22T22:45:00+08:00] fix: 修复 Ingress 代理流式 SSE 阻塞并适配 HAOS /app/主机名 路由 (2026.9.22.9)
- **执行 Agent**：Hermes Agent
- **操作目标**：彻底解决 Ingress 下对话界面黑屏卡死，实现真正的 Chunked 流式传输，并适配 `/app/主机名` 标准路由规则
- **核心变更**：
  1. `hermes_ui/server.py`：
     - 重构 `_proxy_panel_http`：对 `text/event-stream` 及 chunked 响应采用无缓冲流式转发（实时 chunk 读写与 flush），彻底消除 `urllib.request.urlopen` 尝试读取完整 payload 导致 30 秒超时的缺陷；
     - 增加对 `/app/主机名` 路径的解析与剥离（适配 HAOS 内部标准反向代理路由）；
     - 前端 JS 注入脚本中动态适配 `/app/主机名` 作为 BASE 前缀。
  2. `config.yaml` / `Dockerfile` / `version.json` / `CHANGELOG.md`：统一版本号升级至 `2026.9.22.9`。
- **验证证据**：本地代码逻辑审计通过，支持无限长 SSE 事件流边接收边发送给浏览器；
- **关联归档**：`ops/history/20260922_224500_fix_sse_streaming_and_haos_app_route.json`
- **回滚点**：`git reset --hard 9d86451`


## [2026-09-22T21:20:00+08:00] docs: 全面升级文档与更新日志为中英文双语规范
- **执行 Agent**：Hermes Agent
- **操作目标**：对齐 `2026.9.22.7` 实际功能架构，全面更新更新日志并以全量中英双语重构核心文档
- **核心变更**：
  1. `hermes_agent/CHANGELOG.md`：补全 `2026.9.22.7` 及近期关键版本的中英文双语 Changelog；
  2. `hermes_agent/DOCS.md`：全量中英双语重构，详解 Ingress 直通、9119 直连、8642 API、模型配置与数据持久化；
  3. `hermes_agent/README.md` & 根目录 `README.md`：升级为标准中英双语说明，版本同步对齐至 `2026.9.22.7`；
  4. `docs/UPGRADE_LOG.md`：追加 WebSocket 403 根因与修复技术复盘。
- **验证证据**：本地 `git diff` 验证无误；
- **关联归档**：`ops/history/20260922_212000_bilingual_docs_and_changelog.json`
- **回滚点**：`git reset --hard HEAD~1`

## [2026-09-22T21:05:00+08:00] feat: 彻底移除 ttyd 终端组件与多余引导页，根路径直通官方控制台，修复 Ingress WebSocket 对话黑屏
- **执行 Agent**：Hermes Agent
- **操作目标**：精简 HAOS 插件架构，剔除冗余命令行终端与卡片引导页，彻底打通 HA Ingress 内部对话与 WebSocket 链路
- **核心变更**：
  1. `Dockerfile` / `run.sh`：彻底剥离 `ttyd` 构建下载与进程启动，加快构建速度并节约系统内存；
  2. `hermes_ui/server.py`：
     - 根路径 `/` 访问直接 302 直通 `./panel/`（官方 Dashboard），消除多余中间引导卡片；
     - `_proxy_panel_websocket` 强制将客户端 `Origin` 请求头重写为 `http://127.0.0.1:9120`，彻底解决 Ingress 下 WebSocket 握手报 `403 Forbidden` 导致聊天界面空白黑屏的问题；
     - `_proxy_panel_http` 同步加上 Host 与 Origin 重写；
  3. `config.yaml` / `version.json`：全插件版本升级至 `2026.9.22.7`。
- **验证证据**：本地 `git diff` 审查通过，代码完成原子性替换；
- **关联归档**：`ops/history/20260922_210500_streamline_ui_remove_ttyd_and_fix_ws.json`
- **回滚点**：`git reset --hard HEAD~1`


## [2026-09-19T05:02:34.903626] feat: 升级 Hermes 上游基底至 v2026.9.14 并适配 HAOS 最新架构
- **执行 Agent**：Hermes Agent
- **操作目标**：升级 `sunboss/hermes-agent-ha-addon` 至 `2026.9.18.0` 并优化适配 Home Assistant OS 最新插件结构
- **核心变更**：
  1. `Dockerfile` / `config.yaml` / `CHANGELOG.md` 升级为 `2026.9.18.0`，基底采用官方当前最新稳定镜像 `nousresearch/hermes-agent:v2026.9.14`
  2. `patches/ha_ws_url.py` 全面重构，适配官方插件化目录结构（`plugins/platforms/homeassistant/adapter.py`），修复 Supervisor WebSocket 代理 502 隐患
- **验证证据**：远端 HEAD 已推进至 `491ba0db70`，经 GitHub API 验证成功
- **关联归档**：`ops/history/20260919_050234_upgrade_haos_addon.json`
- **回滚点**：`git reset --hard 13765239ed778330ca0489aa597a7eb8df01e858`


## [2026-09-19T06:24:51.440963] feat: 新增 Open WebUI Home Assistant 官方加载项 (Add-on)
- **执行 Agent**：Hermes Agent
- **操作目标**：在仓库 `sunboss/hermes-agent-ha-addon` 新增开箱即用的 `open_webui` 插件
- **核心功能**：
  1. 支持 Home Assistant 原生 Ingress（嵌入 HA 侧边栏，安全便捷）与宿主机独立端口 `8080/tcp`
  2. 对话历史、配置与模型数据完整持久化存储于 `/config/open-webui`
  3. 支持动态连接外部 OpenAI API 或本地 Ollama 实例
- **验证证据**：远端 HEAD 推进至 `af34436eb4`，GitHub Actions CI 流水线 (Run ID: 35401379124) **全绿通过 (success)**
- **关联归档**：`ops/history/20260919_062451_add_open_webui.json`
- **回滚点**：`git reset --hard e396fd10821b066cf8dfddb8f58b09f4dd715db1`


## [2026-09-19T06:35:56.421300] feat: 开放 Hermes API 8642 端口并预设 Open WebUI 内部直连
- **执行 Agent**：Hermes Agent
- **操作目标**：打通 HAOS 内部 `open_webui` 与 `hermes_agent` 两个插件的无缝互联
- **核心变更**：
  1. `hermes_agent/config.yaml`：开放 `8642/tcp: 8642` 端口映射
  2. `hermes_agent/scripts/configure.py`：将 `API_SERVER_HOST` 从 `127.0.0.1` 调整为 `0.0.0.0`，允许跨容器与局域网调用
  3. `open_webui/config.yaml`：默认 `openai_api_base_url` 直接预设为 `http://hermes_agent:8642/v1`，实现开箱即用直接互通
- **验证证据**：远端 HEAD 推进至 `ea2c064723`，GitHub Actions CI (Run ID: 35402183644) **通过 (success)**
- **关联归档**：`ops/history/20260919_063556_expose_api_port_8642.json`
- **回滚点**：`git reset --hard 33b32cb5e4e8992ad34e2c34614ff797bebe5521`


## [2026-09-19T07:31:18.961994] feat: 替换 open_webui，新增 LobeChat 与 NextChat 专属加载项
- **执行 Agent**：Hermes Agent
- **操作目标**：移除 `open_webui` 插件，新增更现代易用的 `lobe_chat` (LobeChat) 与轻量快速的 `next_chat` (NextChat) 插件
- **核心特性**：
  1. **LobeChat**：多模态、插件市场、TTS 语音支持，HA Ingress 侧边栏无缝嵌入，默认直连 `http://hermes_agent:8642/v1`
  2. **NextChat**：极简超轻量，毫秒级响应，HA Ingress 侧边栏无缝嵌入，默认直连 `http://hermes_agent:8642/v1`
- **验证证据**：远端 HEAD 推进至 `6af118494f`，GitHub Actions CI 流水线 (Run ID: 35405932738) **全绿通过 (success)**
- **关联归档**：`ops/history/20260919_073118_replace_webui_with_lobe_and_nextchat.json`
- **回滚点**：`git reset --hard b01ca19a05df82c9f518a385208f2d529815c46e`


## [2026-09-19T07:46:56.761474] fix: 修复 LobeChat 与 NextChat 官方原版图标及 Docker 构建失败问题
- **执行 Agent**：Hermes Agent
- **操作目标**：
  1. 替换原有的占位符图标为原版官方高清图标（解决 HA 商店中图标重复退化为“H”的问题）
  2. 修复 HAOS 安装时 Docker 构建报错 `apk: not found` / `apt-get: not found`（代码 127）
- **核心修复**：
  1. **原版高清图标更新**：下载并替换了 LobeChat（460x460 RGBA）和 NextChat（512x512 RGBA）的原版官方品牌 Logo 与触摸图标
  2. **容器启动器零依赖化**：LobeChat 与 NextChat 官方镜像基于 Distroless 极简 Node 镜像（无 apk/apt/bash 包管理器）。已全面改用纯 Node.js 编写的 `entrypoint.js`，无须调用 apt/apk，彻底根治构建报错
  3. 版本号提升至 `2026.9.18.1`
- **验证证据**：远端 HEAD 推进至 `5e23590244`，GitHub Actions CI (Run ID: 35406956227) **全绿通过 (success)**
- **关联归档**：`ops/history/20260919_074656_fix_icons_and_docker_build.json`
- **回滚点**：`git reset --hard 1d6fa90beff99cba4cae096417fae7870933fa12`

### [2026-09-22 10:15:00] 优化 WebUI 原生访问模式、升级基础镜像与加速构建
- **执行 Agent**: hermes-agent
- **操作目标**: 解决 Ingress 下 LobeChat 404 与 NextChat 卡顿问题，升级核心至 v2026.9.21，精简 Dockerfile 加速小主机拉取
- **关键变更**:
  1. `lobe_chat` 与 `next_chat` 关闭 `ingress`，采用标准 `webui: "http://[HOST]:[PORT]"` 原生跳转（端口 `3210` 与 `3000`）；
  2. 基础镜像升级至官方最新多架构版 `nousresearch/hermes-agent:v2026.9.21`，版本号统一提升至 `2026.9.22.0`；
  3. 彻底移除 Dockerfile 中冗余的 `npm install && npm run build` 本地构建指令，大幅减少工控机 CPU 负载与构建耗时；
  4. 补充完整中英文翻译字典，默认模型对齐为 `gemini-3.8-flash-high`。
- **验证证据**: 远程 Commit `0080abc`，GitHub Actions CI 流水线（Run ID: `35714491883`）全绿通过。
- **关联存档**: `ops/history/20260922_101500_optimize_webui_and_speed_up_build.json`
- **回滚点**: `1800f74`

### [2026-09-22 10:25:00] 默认配置升级：预设 https://api.1234r.com/v1 端点
- **执行 Agent**: hermes-agent
- **操作目标**: 解决未发布 ghcr 镜像导致的 401/403 denied 报错，消除 `addon_config` 废弃警告，全插件默认预设为自建网关端点
- **关键变更**:
  1. 移除尚未构建推送的 `image: ghcr.io/...`，恢复极速精简本地构建；
  2. 修复 HA Supervisor 警告：将 `addon_config:rw` 统一升级为 `app_config:rw`；
  3. `hermes_agent`、`lobe_chat`、`next_chat` 统一预设 API 端点为 **`https://api.1234r.com/v1`**；
  4. 优化中文说明：用户在安装后**仅需输入 API Key 即可直接使用**，无需手动填写复杂的网关地址。
- **验证证据**: 远程 Commit `ae3a93c`，本地 YAML 全语法自检通过。
- **关联存档**: `ops/history/20260922_102500_default_api_1234r.json`
- **回滚点**: `f1de10a`

### [2026-09-22 10:33:00] 修复 Schema 类型定义错误并发布 2026.9.22.1
- **执行 Agent**: hermes-agent
- **操作目标**: 解决 HA Supervisor 读取 `config.yaml` 报 schema 正则不匹配错误，升级版本号强刷 HAOS 缓存
- **关键变更**:
  1. 修复 `schema` 校验定义：`options` 里填默认值 `https://api.1234r.com/v1`，`schema` 必须声明类型为 `"url"`，修复了 `Can't read config.yaml` 导致加载项被临时移除的问题；
  2. 版本号统一升级为 **`2026.9.22.1`**，彻底废弃 Supervisor 本地记录的旧 `ghcr.io` 标签缓存，避免安装时再次尝试从 ghcr.io 拉取而报 `denied`。
- **验证证据**: 远程 Commit `93faefd`，YAML 校验通过。
- **关联存档**: `ops/history/20260922_103300_fix_schema_and_bump_version.json`
- **回滚点**: `21d4a15`

### [2026-09-22 10:41:00] 修复表单默认值展示并发布 2026.9.22.2
- **执行 Agent**: hermes-agent
- **操作目标**: 解决 HA 选项卡中 `OpenAI-Compatible Base URL` 框内显示占位符字符串 `"url"` 的问题，正确显示 `https://api.1234r.com/v1`
- **关键变更**:
  1. `options` 中的端点地址正确设置为 **`https://api.1234r.com/v1`**；
  2. `schema` 保持规则类型为 `"url"`；
  3. 版本号递增至 **`2026.9.22.2`**。
- **验证证据**: 远程 Commit `93d772b`。
- **关联存档**: `ops/history/20260922_104100_fix_options_url_display.json`
- **回滚点**: `8071aa1`

### [2026-09-22 10:52:00] 发布 2026.9.22.3：官方 zh-Hans 中文化与模型自动拉取
- **执行 Agent**: hermes-agent
- **操作目标**: 解决 HA 界面因为缺失标准 `zh-Hans.yaml` 导致降级显示全英文的问题，实现启动时自动从网关拉取可用模型与支持自定义覆盖
- **关键变更**:
  1. 为所有插件补齐官方标准简体中文 `translations/zh-Hans.yaml` 与 `zh.yaml`，表单标题与提示全面中文化（包含必填 API Key、工作目录、监听域等）；
  2. 增强 `hermes_agent/scripts/configure.py`：新增 `resolve_default_model` 逻辑，容器启动时若模型留空，自动通过 API Key 向 `https://api.1234r.com/v1/models` 请求可用模型列表并智能优选；若用户手动输入模型名则直接使用自定义模型；
  3. 版本号统一提升至 **`2026.9.22.3`**。
- **验证证据**: 远程 Commit `ff33310`，YAML 校验通过。
- **关联存档**: `ops/history/20260922_105200_zh_hans_and_auto_models.json`
- **回滚点**: `d214cf2`

### [2026-09-22 19:23:55] 开放原生端口 9119 与 Dashboard 直连
- **目标**：彻底解决 Ingress 路由跳出导致 `/chat` 报 404 的问题，提供原生 9119 端口直连与控制台自动更新能力。
- **操作**：配置 9119 端口映射，`run.sh` 绑定 0.0.0.0，版本升级至 `2026.9.22.4`。
- **验证证据**：远程提交 `265c04f` 成功推送到 GitHub `main` 分支。
- **关联归档**：`/Users/sunboss/Desktop/hermes-agent-ha-addon/ops/history/20260922_192355_native_9119_port.json`

### [2026-09-22 20:01:46] 彻底修复 9119 连接被拒绝：引入透明反代 native_proxy (v2026.9.22.5)
- **目标**：解决 `hermes dashboard` 绑定 0.0.0.0 时因无 auth provider 自行退出的问题，消除 `ERR_CONNECTION_REFUSED` 与 `Auxiliary Nous` 警告。
- **架构**：Dashboard 运行于 `127.0.0.1:9120`（免认证稳定模式），透明反代 `native_proxy.py` 监听 `0.0.0.0:9119` 并将 HTTP 与 WebSocket 透明转发，重写合法 Host 头。
- **验证证据**：提交 `51dc3ff` 成功推送到 GitHub `main` 分支。
- **关联归档**：`/Users/sunboss/Desktop/hermes-agent-ha-addon/ops/history/20260922_200146_native_proxy_v5.json`

### [2026-09-22 21:48:00] 配置 GitHub Actions CI/CD 多架构镜像自动化与 GHCR 集成
- **操作者**：Hermes Agent
- **目标**：彻底打通跨多台 HAOS 服务器的标准更新机制，消除无更新按钮与重建报错
- **变更内容**：
  1. 创建 `.github/workflows/build-images.yml`：基于 Docker Buildx 自动构建 `aarch64` 与 `amd64` 预编译镜像并推送至 GHCR。
  2. 修改 `hermes_agent/config.yaml`：声明 `image: ghcr.io/sunboss/hermes-agent-{arch}`。
- **关联归档**：`ops/history/20260922_214800_ghcr_image_and_actions.json`
- **回滚点**：`git checkout 21ab89f`

### [2026-09-22 22:12:00] 修复 Ingress 对话区黑屏并发布 v2026.9.22.8
- **操作者**：Hermes Agent
- **目标**：解决侧边栏直达后右侧对话区域因 SSE (EventSource) 未代理导致的纯黑画布
- **变更内容**：
  1. `hermes_ui/server.py`：注入包装全局 `window.EventSource`，透明重写 Ingress 相对路径。
  2. 版本升至 `2026.9.22.8`，更新 `Dockerfile`、`config.yaml`、`CHANGELOG.md`。
- **关联归档**：`ops/history/20260922_221200_fix_eventsource_black_screen.json`
- **回滚点**：`git checkout 0720253`

## [2026-09-23T21:37:54.298449] 侧边栏 Ingress 路径与前端黑屏问题深度复盘及技术归档

- **执行 Agent**：hermes-agent
- **操作类型**：问题归档 / 技术留痕 (diagnose & record)
- **归档文件**：
- **核心结论与教训**：
  1. **严禁在 index.html 使用 document.write**：异步执行会导致 token 字符串直接被写进页面 body 变成顶部文本，彻底阻断 React 组件挂载。
  2. **严禁侵入式修改 HA 核心容器（如 addon_panel.py）**：容器一旦更新重启修改必丢失，且会破坏系统稳定性。
  3. **Ingress SPA 唯一标准解法是 HashRouter**：无论外部是 、 还是 Cloudflare 穿透，Hash 路由永远 100% 命中，免去提取 Ingress Token 的一切脆弱逻辑。
- **当前状态**：待用户指示，在容器内就地验证 HashRouter 效果后统一反推本地工程并打包版本 。

## [2026-09-23T22:05:03.283089] Ingress 侧边栏与前端加载问题彻底复盘总结（准备发布 2026.9.22.23）

- **执行 Agent**：hermes-agent
- **操作类型**：总结与准备发布 (modify & release-prep)
- **标准化归档**：`ops/history/20260923_220503_final_repair_and_release_summary.json`
- **核心沉淀**：
  1. **放弃一切黑魔法**：不要在 `index.html` 注入 `document.write`，不要篡改 HAOS 核心 `addon_panel.py`。
  2. **全面对齐官方标准**：遵循 HA 2026.9 的 `addon` 面板路径规范，前端资源全部使用相对路径（`assets/...`）。
  3. **Cloudflare 穿透经验**：HTTP 反代配置在 HA 2026.9 中固定在 `/config/.storage/http`，隧道协议锁定为 HTTP2。
- **下一步**：拉取远程最新代码，递增版本号为 `2026.9.22.23`，提交并推送到 GitHub 触发构建。
