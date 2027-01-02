# Changelog

All notable changes to ChengOS are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

Each released section is committed *before* its annotated tag, so the GitHub
Release body is always reproducible from the tagged source.

## Release note conventions

Every release section must declare its rollback compatibility so operators and
`chengos.sh rollback` agree on what is safe:

- `Migration policy: reversible` — the release adds no destructive schema change
  and the previous release can run against the migrated database. Automatic
  rollback is permitted.
- `Migration policy: irreversible` — the release drops or rewrites data that the
  previous release cannot read. Automatic rollback is refused; the manual
  recovery procedure in `chengflow/docs/release-operations-guide.md` applies.

## [Unreleased]

### Changed

- `chengos.sh update` downloads the release package from the Cloudflare R2
  mirror (`dl.chengos.com`) and verifies its SHA-256, falling back to GitHub.
  It can also find the latest version there when GitHub is unreachable. Set
  `CHENGOS_RELEASE_MIRROR_URL=` (empty) to use GitHub only.

## [0.4.6] - 2027-01-02

### Release notes

ChengOS v0.4.6 fixes desktop packaging by removing stale references to the retired bundled workflow-templates directory after templates moved to online Hub distribution.

- Desktop Packaging Fix: Removed workflow-templates staging, bundle resource declarations, environment defaults, Windows MSI directory creation, and build-script checks from chengflow-ui so desktop installers build cleanly from the Hub-distributed layout.

### Notes

- Migration policy: reversible

## [0.4.5] - 2027-01-02

### Release notes

ChengOS v0.4.5 switches templates to online Hub distribution, adds Cloudflare R2 release mirroring with GitHub fallback, overhauls agent tool calling and multimodal LLM handling, and retires legacy UI page and RBAC guard nodes.

- Online Template Hub: Templates now default to online Hub distribution (TEMPLATE_SOURCE=hub) with versioned bundles, cache settings, a template sync dialog in ChengFlow UI, and a template discover pane in ChengApp; bundled template directories have been removed from the package.
- Release Mirror & Installer: chengos.sh downloads and updates from the Cloudflare R2 mirror (dl.chengos.com) with SHA-256 verification and automatic GitHub fallback, and auto-installs Node.js in native mode.
- Agent & LLM Improvements: Overhauled tool calling, observation accuracy, context compaction, and tool-call budget wrap-up; declared per-model input modalities with normalized audio/video/text attachments; split provider configs into a per-provider directory; added a JSON-RPC CLI front-end.
- Chat & Desktop UX: Added approval cards in ChengApp, routed subflow approval events, preserved attachments when rewinding or retrying messages, and vendored openssl-sys for Windows builds.
- Breaking / Cleanup: Retired legacy ui/* page nodes and RBAC guard nodes/UI, dropping the unused ui_routes, ui_pages, ui_page_configs, and sites tables (irreversible migration); social publishing is gated behind server environment configuration.

### Added

- feat(deploy): gate social publishing by env and strip it from public extension packages
- feat(deploy): add template source and cache settings
- feat(deploy): update from the R2 mirror, falling back to GitHub
- feat(deploy): download the release package from R2, falling back to GitHub

### Changed

- chore(deploy): sync nodes-zh-overrides.json from chengflow
- chore(deploy): remove bundled template directories and references
- chore(deploy): reflect hub as default TEMPLATE_SOURCE
- chore(deploy): sync config, workflow-templates, and skill-templates from chengflow
- chore(deploy): split provider configs into per-file directory and sync ui index
- chore(deploy): auto-install Node.js in native mode and sync ui index

### Other

- ci: mirror release downloads and chengos.sh to Cloudflare R2

### Notes

- Migration policy: irreversible
- Automatic rollback to the previous release is NOT supported for this
  version. Follow the manual recovery procedure in
  `chengflow/docs/release-operations-guide.md`.

## [0.4.4] - 2026-12-26

### Release notes

ChengOS v0.4.4 adds LLM reasoning effort controls across providers, introduces social media publishing workflows and browser-extension publishing for YouTube Studio, adds resumable large-file artifact uploads, and fixes canvas drag-and-drop on Windows Desktop.

- LLM Reasoning Effort: Configurable reasoning effort setting across supported LLM providers with matching editor labels and node locale updates.
- Social Publishing & Media Extension: New social post storage, publish targets, workflow nodes (social/create_post, social/update_post_copy, social/get_post_status), social-publishing template, editor publishing pages, and YouTube Studio browser extension publishing.
- Large File Uploads: Resumable artifact uploads for large media files and direct download redirect bypass.
- Windows Desktop Fix: Disabled Tauri's native drag-drop interceptor on WebView2 so dragging nodes and workflows onto the canvas works reliably on Windows.
- Code Index Fix: Respects directory-level .gitignore rules for files inside ignored directories.

### Changed

- chore(deploy): sync config and workflow-templates for v0.4.4

### Notes

- Migration policy: reversible

## [0.4.3] - 2026-12-25

### Release notes

ChengOS v0.4.3 adds ChengAPI and Cloudflare Clef provider support, expands main_chat routing with web research and private knowledge-base RAG sub-workflows, and refines the workflow editor and mobile chat experience.

- ChengAPI & Auto Model Selection: One-click ChengAPI connection with model capability metadata, plus automatic model selection and user LLM preferences across backend and editor.
- Cloudflare Clef Decision Routing: New Clef decision provider with measured calibration profiles and full editor UI support.
- Expanded main_chat Routing & RAG: Added web_research and knowledge_rag sub-workflows with default knowledge-base selection and conditional retrieval ports; published main-chat as an active template.
- Editor & Chat UX: Replaced the running node's dot marquee with a subtle border light-sweep animation; ChengApp opens hosted conversations at the newest messages and pins arrivals.
- Reliability: Shared child conversation handling for unnamed subflow sessions and improved desktop packaging.

### Changed

- chore(deploy): sync config and workflow-templates for v0.4.3
- chore(deploy): sync ui, config, and workflow-templates

### Notes

- Migration policy: reversible

## [0.4.2] - 2026-12-14

### Release notes

v0.4.2 adds workspace-scoped custom routing shortcuts across ChengFlow and ChengApp, a chat-first mobile shell with automatic default main-chat agent selection, and a cleaner credentials settings layout.

- Routing shortcuts: workspaces can now create and delete custom routing shortcuts directly from the chat shortcut picker without editing global YAML, with tighter main-chat routing recovery for blank inputs and truncated subflow envelopes.
- ChengFlow UI: credential and coding-agent creation/editing move into compact header modals while keeping the expanded credentials list focused; assistant execution traces collapse into a single folded container.
- ChengApp mobile: opens into a chat-first home view with drawer navigation, auto-seeds and selects the default main_chat agent on login, supports workspace shortcut management in selection dialogs, and polishes Android system insets, popover dismissal, and memory controls.
- Deploy: synced updated node i18n, provider config, shortcuts config, and main-chat workflow templates into the release bundle.

Database: no schema migrations. Rolling back to v0.4.1 is supported.

### Changed

- chore(deploy): sync config and workflow-templates from chengflow

### Notes

- Migration policy: reversible

## [0.4.1] - 2026-11-24

### Release notes

v0.4.0 adds the Antigravity coding-agent CLI (managed Google sign-in), agent-assisted Claude login, nested sub-workflow child conversations in chat, and a verified PostgreSQL bundle for the OpenWrt appliance.

- Antigravity CLI provider: install, status and probes in deploy (`deploy/cli/antigravity.sh`), Google-account connect flow in settings, optional egress allowlist and token redaction. The interactive ACP transport ships behind a default-off switch.
- Claude Code: agent-assisted login, and an interactive permission mode that stays gated off until a release has been probed.
- Chat: sub-workflow runs appear as nested child conversations you can open and continue; document and table references carry through CLI turns; thinking and tool activity collapse into one expandable row.
- Editor: frameless loop containers with anchor cards and member tags; multi-select workflow picker for multi-value fields.
- OpenWrt: PostgreSQL packages are normalized into a verified rootfs-v1 bundle.
- Mail node exposes its operation as an LLM field with clearer SMTP errors.
- Deploy no longer packages the gateway SPA; chengflow-sdk is now only the `@chengflow/chat` library.

Database: two additive migrations (sub-workflow child links). Rolling back to v0.3.1 is supported.

### Other

-  发版改动

### Notes

- Migration policy: reversible

## [0.4.0] - 2026-11-24

### Release notes

v0.4.0 adds the Antigravity coding-agent CLI (managed Google sign-in), agent-assisted Claude login, nested sub-workflow child conversations in chat, and a verified PostgreSQL bundle for the OpenWrt appliance.

- Antigravity CLI provider: install, status and probes in deploy (`deploy/cli/antigravity.sh`), Google-account connect flow in settings, optional egress allowlist and token redaction. The interactive ACP transport ships behind a default-off switch.
- Claude Code: agent-assisted login, and an interactive permission mode that stays gated off until a release has been probed.
- Chat: sub-workflow runs appear as nested child conversations you can open and continue; document and table references carry through CLI turns; thinking and tool activity collapse into one expandable row.
- Editor: frameless loop containers with anchor cards and member tags; multi-select workflow picker for multi-value fields.
- OpenWrt: PostgreSQL packages are normalized into a verified rootfs-v1 bundle.
- Mail node exposes its operation as an LLM field with clearer SMTP errors.
- Deploy no longer packages the gateway SPA; chengflow-sdk is now only the `@chengflow/chat` library.

Database: two additive migrations (sub-workflow child links). Rolling back to v0.3.1 is supported.

### Added

- feat(deploy): add Antigravity CLI install, status and probes
- feat(deploy): normalize PostgreSQL packages into a verified rootfs-v1 bundle

### Changed

- chore: ignore local coding-agent probe captures

### Other

- Claude interactive: release probe harness, canary artifacts, env switches
- Record canary run 1; add --allowlist option to the release probe
- Antigravity: plan decision D13 and egress test harness
- Add Antigravity release probe and development plan
- deploy: refresh presets, i18n, skill templates and chat workflows
- deploy: stop packaging the gateway SPA from chengflow-sdk

### Notes

- Migration policy: reversible

## [0.3.1] - 2026-11-16

### Release notes

<!-- Maintainer: describe the user-facing changes, required migration
     steps, and any rollback limitation before publishing. -->

### Added

- feat(deploy): ship skill-templates; keep skills/ as runtime data
- feat(openwrt): prepare and upload release assets locally
- feat(deploy): add systemd boot autostart for native installs
- feat(openwrt): add signed self-service installer

### Changed

- chore: update gitignore
- docs: update node name in deploy README
- docs(deploy): document browser takeover and handoff env defaults
- chore(deploy): stop tracking runtime Skill instances
- docs(readme): point links to chengos.com domains
- docs(readme): use transparent terracotta ChengOS mark
- docs(readme): lead with Windows desktop and use ChengOS logo
- docs(deploy): add Windows and ARM64 usage guide and ChengOS logo

### Fixed

- fix(openwrt): import release-dir Skill files into the persistent skills root

### Other

- logo
- style(logo): use brand terracotta #C96442 for the ChengOS mark
- ci: type-check backend for Windows target

### Notes

- Migration policy: reversible

## [0.3.0] - 2026-10-24

### Release notes

<!-- Maintainer: describe the user-facing changes, required migration
     steps, and any rollback limitation before publishing. -->

### Changed

- chore(sandbox): document deny-only CLI sandbox mode and update environment templates
- chore(deploy): document TRUST_PROXY_HEADERS and gate the desktop LAN build
- docs(release): 只保留最新发布说明 v0.2.1
- chore: uqdate deploy/hybrid/install directory

### Fixed

- fix(deploy): run managed PostgreSQL on a free port when 5432 is taken

### Other

- New features: Native installation and configuration for Codex and Claude Code, browser handoff setup, and OpenWrt router packaging. Changes: Single-user deployments without an allowlist now switch to “deny-only” mode instead of directly disabling the CLI; TRUST_PROXY_HEADERS has been documented; version pinning and rollback have been added to the release process. Upgrade notes: Upgrading from v0.2.1, changes in CLI sandbox behavior, and the impact of the deprecation of CHENG_CLI_SANDBOX_PERMISSIVE. Migration strategy: Reversible, consistent with the Unreleased statement in CHANGELOG.md.
- Add browser handoff and remembered-profile settings to deployment config.
- Add OpenWrt appliance packaging and tighten Claude Code shell defaults.
- Add Claude Code task-mode setup beside the Codex installer.
- Add single-user web default scope to the Codex setup
- Add native coding-agent CLI (Codex) setup to the deployment tooling

### Notes

- Migration policy: reversible

## [0.3.0] - 2026-10-24

### Release notes

See `deploy/RELEASE_NOTES_v0.3.0.md` for the full user-facing notes, upgrade
steps, and known limitations.

### Added

- Native coding-agent CLI setup for Codex (npm-verified, no Node required) and
  Claude Code, with activation probes and one locked `.env` transaction.
- Single-user web default scope for coding agents (`--enable-web-default-scope`),
  refused unless sign-in mode is `single` with managed credentials on.
- Browser handoff and remembered-profile settings in deployment config.
- OpenWrt appliance packaging under `deploy/openwrt/`.
- Release contract: authoritative root `VERSION`, `release.sh` maintainer entry
  point, and `scripts/check-release-consistency.sh` validation gate.
- Self-identifying build outputs: versioned native archive with `.sha256`
  checksum and detached signature, plus `scripts/verify-release-archive.sh`.
- One embedded runtime version across all Rust components
  (`cheng_common::version`), surfaced by `cheng-api --version`, `cheng --version`
  and the `/health` response.
- Immutable Docker releases: API/UI/App/CLI images published under exact tags
  with OCI version/revision/source labels and a `release-manifest.json` asset.
- Safe native update with checksum/signature verification, staged replacement,
  versioned backups, bounded health check, automatic restore, and
  `chengos.sh rollback`.
- Version-pinned Docker update and rollback driven by `CHENGOS_VERSION`.
- Release gates (`scripts/test-release-contract.sh`) and the operations guide
  `chengflow/docs/release-operations-guide.md`.

### Changed

- CLI sandbox: single-user deployments without `CHENG_CLI_ALLOWED_ROOTS` now
  run CLI sessions in deny-only mode (any readable directory except system,
  home, credential, and `.env` locations) instead of disabling them. A set
  allowlist is always enforced, multi-user deployments still require one, and
  an allowlist entry can no longer expose a protected system directory. New
  native (hybrid) and loopback desktop installs no longer set an allowlist by
  default; Docker keeps `/app/workspace`.
- Code indexing follows the same policy: an invalid or missing allowlist no
  longer means unrestricted indexing, and protected locations are refused.
- `CHENG_CLI_SANDBOX_PERMISSIVE` is deprecated and ignored.

### Notes

- Upgrading: existing `.env` files keep their active `CHENG_CLI_ALLOWED_ROOTS`
  line, so CLI behavior does not change. To opt into deny-only mode on a
  single-user install, comment that line out and restart. A setup that relied
  on `CHENG_CLI_SANDBOX_PERMISSIVE=true` to tolerate an invalid allowlist entry
  now has CLI disabled until the entry is fixed or removed.
- CLI sessions and code indexing can no longer start in a directory that
  contains the deployment `.env` (for example the install root or `/opt`),
  even if it is allowlisted. Start from the workspace or a project directory.
- Migration policy: reversible

## [0.2.1] - 2026-09-27

### Release notes

<!-- Maintainer: describe the user-facing changes, required migration
     steps, and any rollback limitation before publishing. -->

### Added

- feat(deploy): optional local Laya decision model
- feat(deploy): guided onboarding config and rebuilt UI

### Changed

- chore(release): 移除 rpm 打包并统一 FlowChat 为 ChengApp
- chore(deploy): 同步 chengflow 的决策配置与路由模板
- chore(deploy): 忽略前端构建产物与杂散日志
- docs(deploy): document the sign-in-free demo account

### Other

- revert(deploy): drop guided onboarding config and rebuilt UI
-  版本0.2.0修复构建脚本

### Notes

- Migration policy: reversible

## [0.2.0] - 2026-09-20

### Release notes

v0.2.0 is a packaging and deployment release. ChengOS now ships real installers
instead of a source checkout: a desktop application with an embedded engine, an
Android mobile app, and native `.deb` / `.rpm` packages for Linux (plus `.msi`
on Windows). It also hardens the self-hosted deployment path (Cloudflare Tunnel
origin, configurable trusted-proxy set and listen interface, `chengos.sh
doctor`) and unifies every component under a single `0.2.0` version. The backend
port is now `19225`. See `deploy/RELEASE_NOTES_v0.2.0.md` for the full notes.

### Added

- feat(deploy): add `chengos.sh doctor`; fix doc placement and scrub hostnames
- feat(deploy): add a Cloudflare Tunnel path for the origin
- feat(deploy): make the trusted proxy set and listen interface configurable
- feat(deploy): cloud trial runtime config, release gates and migration checks

### Changed

- chore(release): require ui-server, app-server and http-hardening in the archive
- docs(deploy): add a public-deployment hardening runbook
- chore: stop tracking internal docs/ working documents
- chore: ignore the desktop build staging directory
- chore: desktop app plan and CI workflow (pre-existing)

### Fixed

- fix(release): commit the chengapp version bump in its own repository

### Other

- harden(deploy): stop exposing the API itself in native installs
- harden(deploy): close the native servers' scan hole, wire the Cloudflare edge
-  版本统一化/后端端口修改为19225
-  构建桌面应用
-  demo模式/chengflow-sdk-open-source-plan
-  plan all ok
-  agent-truncation-layer-consolidation-development-plan

### Notes

- Migration policy: reversible

## [0.1.2] - 2026-08-23

### Release notes

<!-- Maintainer: describe the user-facing changes, required migration
     steps, and any rollback limitation before publishing. -->

### Fixed

- fix: restore deleted config images

### Other

-  v0.1.2 is a patch release spanning two days of development across **chengflow** (backend), **chengflow-ui** (frontend), and **chengapp** (desktop/mobile app). This release focuses on **message compression & port schema validation**, **approval whitelist persistence fixes**, **think/tool-call rendering fixes**, **execution archive trace excerpts**, **ChengApp Android build support**, and the **web translation browser extension**.
-  v 0.1.1 版本更新

### Notes

- Migration policy: reversible

## [0.1.1] - 2026-08-19

### Release notes

<!-- Maintainer: describe the user-facing changes, required migration
     steps, and any rollback limitation before publishing. -->

### Added

- feat: release.sh tags all source repos with unified version

### Fixed

- fix: restore deleted config images and update deploy scripts

### Other

- readmd.md Update
- V0.1.0
- 修复 CI: shellcheck 过滤不存在的脚本，避免 chengflow/build.sh 缺失时报错
- 回退版本到 0.1.0
- 回退版本到 0.1.0
- CI 修复：chengflow 不在仓库时跳过 Cargo 版本检查，精简 release.yml 为纯验证
- V0.1.0

### Notes

- Migration policy: reversible

## [0.1.0]

### Added

- Initial ChengOS release baseline: workflow engine, REST/WebSocket API, visual
  editor, channel gateway app, and the `cheng` terminal client.

### Notes

- Migration policy: reversible
