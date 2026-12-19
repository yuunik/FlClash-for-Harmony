---
name: harmony-next
description: HarmonyOS NEXT API, component and guide lookup for the FlClash ohos/ app. Use when the missing fact is an API contract — the exact signature, parameter, permission, since-version or error code of a @kit/@ohos module, an ArkUI component attribute, or a DevEco/hdc/hvigor workflow — and it must come from references/ instead of model memory.
metadata:
  project: flclash-for-harmony
  version: "1.0.0"
  source: linhay/harmony-next.skills v1.3.47 (MIT)
  source-commit: e0fa56f9056dc7d6bc303ca8d753323985086979
  snapshot: Huawei official HarmonyOS docs, API 12-23 plus the API 26 release note
---

# HarmonyOS NEXT reference lookup

This skill is a retrieval layer, not a tutorial. The conventions of *this*
repository — ArkTS restrictions, semantic UI, theme tokens, i18n — live in
`.agents/skills/harmonyos-arkui/`; the build and commit contract lives in
`AGENTS.md`. Load this skill when the missing piece is an **API fact**: a
signature, a parameter, a permission, a since-version, a component attribute, an
error code, or a toolchain behaviour.

Answer API questions from these documents, not from memory, and open at most
three reference files for one question.

## Two document roots

| Root | Contents | Committed |
| --- | --- | --- |
| `references/` (this skill) | the project-tailored API subset: the `@kit`/`@ohos` modules `entry/src/main/ets` imports, the ArkUI components and universal-attribute pages it renders with, the API 26 note, plus the generic upstream guides (app model, multi-device, continuation, performance, publishing, Hypium testing, quick start), copyable templates, and the IDE/emulator playbooks | yes |
| `references/library/` | the complete upstream library (~4,250 files, ~74 MB) after a sync | no, gitignored |

The project-tailored API subset stays deliberately small: an API page is vendored
only when this app's code imports the module or renders the component. The generic
guides, templates and playbooks are kept on disk because they answer concept and
workflow questions without an API lookup. Everything else is fetched on demand, so
a path can be listed in `references/INDEX.md` and still be absent from disk; that
is what `scripts/sync-references.ps1` is for. Do not grow the tracked API subset
without a reason in the diff.

Resolve a document path by trying `references/<path>` first and
`references/library/<path>` second. `references/INDEX.md` catalogs the **whole**
library.

## Read order (progressive disclosure)

1. `references/KITS.md` — identify the kit and the module prefix.
2. `references/TASK_MAP.md` — task to keywords, when the kit is not obvious.
3. `references/INDEX.md` — hit the file path against the full catalog.
4. Open the 1-3 target `.md` files. Never grep the whole tree for prose.
5. `references/LOCAL.md` — what is already bundled, when a path turns out to be missing.

## Lookup commands

```powershell
$HN = Join-Path (git rev-parse --show-toplevel) '.agents/skills/harmony-next/references'

# path first, content second
Select-String -Path "$HN\INDEX.md" -Pattern 'VpnExtensionAbility' | Select-Object -First 5
Select-String -Path "$HN\INDEX.md" -Pattern '@ohos\.net\.' -CaseSensitive | Select-Object -First 10
Get-ChildItem "$HN\JsEtsAPIReference\topics\components" -Filter 'list*'
```

`INDEX.md` lines end in the repository-relative path. `Read` that one file; do
not `Select-String` across `references/` to find prose.

## Entries this project needs most

| Concern | Where to look |
| --- | --- |
| VPN extension process, `VpnExtensionAbility` lifecycle | `JsEtsAPIReference/modules/ohos/@ohos.app.ability.VpnExtensionAbility (三方VPN能力).md`, `@ohos.net.vpnExtension (VPN 增强管理).md` |
| NAPI bridge to the Go core | `ndkGuides/NDK开发与Node-API指南.md`, then `topics/**/*.h.md` under the API index |
| Pages, tabs, sheets, lists, state | `JsEtsAPIReference/topics/components/` (`tabs.md`, `list.md`, `Navigation.md`, `Column.md`, `Text.md`, `Button.md`, …), `@ohos.arkui.StateManagement` |
| Text, language, resources | `@ohos.i18n (国际化-I18n).md`, `@ohos.resourceManager (资源管理).md`, `topics/misc/多语言支持.md` |
| Window, system bars, screen metrics | `topics/misc/窗口管理.md`, `topics/misc/屏幕管理.md`, `@ohos.display`, `@ohos.window` |
| Settings persistence | `@ohos.data.preferences (用户首选项).md` |
| Network state, HTTP, TCP proxy | `@ohos.net.connection`, `@ohos.net.http`, `@ohos.net.vpnExtension` |
| API 26 changes and deprecations | `harmonyos-releases/api-26-release.md`, `topics/misc/版本兼容适配.md` |
| Signing, hdc, logs, DevEco | `ideGuides/应用签名指南.md`, `ideGuides/调试与日志分析.md`, `ideGuides/命令行工具指南.md` |
| App model, package structure, concurrency | `appBasics/应用基础与包结构.md`, `appBasics/应用模型与并发.md` |
| Multi-device, responsive layout, breakpoints | `multiDevice/一次开发多端部署指南.md` |
| Continuation, cross-device handoff | `continuation/自由流转与跨端协同指南.md` |
| Performance, profiler, jank, startup | `performanceAndStandards/性能调优与Profiler指南.md`, `performanceAndStandards/应用体验与性能规范.md` |
| Publishing, AppGallery submission | `publishing/应用上架与发布指南.md` |
| Testing, Hypium, UI/unit tests | `testing/应用测试与Hypium指南.md` |
| Empty-ability scaffold, copyable fixture | `quickStart/ets/minimal-project-scaffold.md`, `templates/empty-ability-app/`; Rust/NAPI bridge: `templates/ndk-rust-ui/` |
| Emulator/HVD, WebView CDP, IDE private tools | `ideGuides/DevEco模拟器私有接口与AI自动化.md`, `ideGuides/ArkWeb WebView CDP调试与字段到达证明.md`, `ideGuides/DevEco Studio IDE私有接口与AI自动化.md`, `ideGuides/运行与环境配置指南.md` |

## Answer constraints

- A signature, parameter list or `since` / `deprecated` note is copied from the
  reference file and cited by path. Never reconstruct an API from memory.
- The snapshot covers API 12-23 plus an API 26 release note; this app compiles
  against API 26. When a page marks `since 26`, or the API is newer than the
  snapshot, say so and verify against the online doc instead of silently
  answering from the older text.
- Answers import through `@kit.*`; `@ohos.*` imports are deprecated at API 26
  (see `AGENTS.md`).
- Answer in ArkTS this repository accepts — no `any`, no destructuring, arrow
  function types only. Cross-check `harmonyos-arkui/references/arkts-restrictions.md`
  before writing a snippet into a reply or a file.
- When a document disagrees with the code under `entry/src/main/ets/`, the code
  wins for behaviour and the document wins for the contract. Reconcile the two
  and state which one you trusted.

## Sync the documents that are not bundled

```powershell
$script = '.agents\skills\harmony-next\scripts\sync-references.ps1'

# what is vendored, what is missing, which upstream commit is pinned
pwsh -File $script -Status

# rebuild the lean subset exactly as LOCAL.md lists it
pwsh -File $script -Vendored

# pull one area on demand into the gitignored library root
pwsh -File $script -Pattern 'types/','errors/'

# pull the whole upstream library (~74 MB, gitignored)
pwsh -File $script
```

Sync writes under `references/library/`, and `-Vendored` rewrites only the paths
already listed in `references/LOCAL.md`. Never commit the library, and never
promote a file from it into the tracked subset without saying so in the reply and
in the commit message.

## Reference wrappers (scripts/)

Resolve this skill's directory once as `HARMONY_NEXT_SKILL_DIR` (the folder that
contains this `SKILL.md`); do not assume `harmony-next/` sits at the repo root.

Three Python 3 wrappers back the IDE/emulator playbooks. They are environment
helpers, **not** this project's build gate: the gate is the `hvigorw` command in
`AGENTS.md`, which must end with `BUILD SUCCESSFUL`. They need a Python 3
interpreter on `PATH`; on a machine without DevEco Studio / an emulator installed
they return a `blocked` / `missingConfig` status instead of pretending the action
succeeded.

| User intent | Script | First command |
| --- | --- | --- |
| Download, install, configure, or validate HarmonyOS Command Line Tools | `commandline_tools_manager.py` | `python3 "$HARMONY_NEXT_SKILL_DIR/scripts/commandline_tools_manager.py" doctor --json` |
| List, clone, diagnose, or launch local DevEco HVD instances | `hvd_manager.py` | `python3 "$HARMONY_NEXT_SKILL_DIR/scripts/hvd_manager.py" doctor --json` |
| Collect bounded HDC device evidence or diagnose WebView DevTools forwarding | `device_evidence_bundle.py` | `python3 "$HARMONY_NEXT_SKILL_DIR/scripts/device_evidence_bundle.py" doctor --json` |

Boundaries:

- DevEco / HVD / hdc discovery falls back to environment variables
  (`DEVECO_SDK_HOME`, `HARMONY_HVD_ROOT`, `HARMONY_EMULATOR`, `HARMONY_HDC`, …);
  do not invent equivalent paths or flags when the wrapper reports a blocked config.
- Some upstream private-interface probes target the macOS DevEco `.app` bundle; on
  Windows those probes do not activate and the wrapper reports the missing config.
- Evidence capture does not install, uninstall, start, stop, or mutate apps.
- If a wrapper is blocked, fall back to the official CLI: `hdc list targets -v`,
  `hdc -t <target> shell uitest dumpLayout`, `screenCap`, `file recv`, `bm dump`,
  `aa dump`, bounded `hilog`.

## Maintenance

The vendored set is pinned to `linhay/harmony-next.skills` v1.3.47 (`e0fa56f`,
2026-12-09): the API subset, the generic guides and templates, and the three
wrapper scripts. To refresh, pass the new commit to `-Ref`, re-run `-Vendored` to
rewrite the same API subset from the new snapshot, regenerate `references/LOCAL.md`
with `-LocalIndex`, and commit the diff under `.agents/skills/harmony-next/`.
Re-check the API subset against the app's imports and component usage at the same
time: a module the code stopped importing no longer earns its place. Keep a
wrapper only while a bundled playbook calls it; drop one that becomes unused.
