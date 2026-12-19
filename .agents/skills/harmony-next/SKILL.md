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
| `references/` (this skill) | the lean subset ported for this project: the `@kit`/`@ohos` modules `entry/src/main/ets` imports, the ArkUI components and universal-attribute pages it renders with, the API 26 note, and the NDK, signing, CLI and log guides | yes |
| `references/library/` | the complete upstream library (~4,250 files, ~74 MB) after a sync | no, gitignored |

The subset is deliberately small: a document is vendored only when this app's
code imports the module or renders the component. Everything else is fetched on
demand, so a path can be listed in `references/INDEX.md` and still be absent from
disk; that is what `scripts/sync-references.ps1` is for. Do not grow the tracked
subset without a reason in the diff.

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

## Maintenance

The subset is pinned to `linhay/harmony-next.skills` v1.3.47 (`e0fa56f`,
2026-12-09). To refresh, pass the new commit to `-Ref`, re-run `-Vendored` to
rewrite the same lean subset from the new snapshot, regenerate `references/LOCAL.md`
with `-LocalIndex`, and commit the diff under `.agents/skills/harmony-next/`.
Re-check the subset against the app's imports and component usage at the same
time: a module the code stopped importing no longer earns its place.
