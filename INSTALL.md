# Install Guide

## Add the repository to Home Assistant

1. In Home Assistant, open `Settings -> Add-ons -> Add-on Store`.
2. Open the overflow menu and choose `Repositories`.
3. Add your GitHub repository URL.
4. Open the new `Hermes Agent` add-on entry.

## Recommended first configuration

Use a narrow first-run setup:

- `llm_model`: leave empty to auto-detect from your gateway `/v1/models` (defaults to `gemini-3.8-flash-high` if unavailable), or set an explicit agentic / tool-calling model such as `gemini-3.8-flash-high`, `deepseek-v3`, `claude-3-5-sonnet`, `gpt-4o`, `gemini-2.5-pro`.
  **Do NOT use** base models without tool-calling support.
- `auth_mode`: `api_key` (default) uses `openai_api_key` + `openai_base_url` (or `openrouter_api_key`).
- `openai_base_url`: OpenAI-compatible API endpoint (default `https://api.1234r.com/v1`).
- `openai_api_key`: your API key for `openai_base_url`.
- `openrouter_api_key`: optional, if using OpenRouter.
- `auth_storage_path`: keep `/config/auth` (persisted under `app_config` `/config`).
- `terminal_backend`: start with `local` unless you specifically need another Hermes backend.
- `watch_domains`: start with `climate`, `binary_sensor`, or `light`.
- `watch_all`: keep `false`.
- `cooldown_seconds`: leave `30`.
- `messaging_cwd`: keep `/config/workspace`.
- `api_server_key`: optional, to protect the port `8642` OpenAI-compatible API server.

## First boot validation

After starting the add-on, check the logs for these milestones:

1. The wrapper script starts without shell errors.
2. Hermes writes `/data/.env`, `/data/config.yaml`, and `/data/auth/session.json`.
3. Hermes starts the gateway successfully.
4. The ingress UI becomes available through `OPEN WEB UI`.
5. The dedicated ttyd terminal page loads through **进入命令行面板** and keeps working on narrow mobile screens.
6. `GET /auth/status` returns a valid JSON auth bridge state.
7. In `auth_mode=api_key`, a test message returns a Hermes response inside the Web UI.
8. In `auth_mode=web_login`, the bridge can generate a login URL and store session state after callback exchange.

## Browser login status

`auth_mode=web_login` now covers login URL generation, callback exchange, refresh, logout, session persistence, and the local OpenAI-compatible shim route consumed by Hermes.
The main thing still left to validate in a live environment is your real OAuth client configuration.

## If startup fails

Check these first:

- Wrong or missing model credentials
- Unsupported model id in `llm_model`
- Pull failure for the upstream official Hermes image
- Too-broad Home Assistant watch settings creating noisy startup behavior
- Hermes API server not responding on the internal loopback port for the UI proxy
- Invalid auth bridge state under `/data/auth/session.json`

