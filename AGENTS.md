# AGENTS.md

Rules for AI coding agents working in `ohos/`, the native HarmonyOS NEXT client
of FlClash. Human contributors follow the same commit rules; the sections above
them describe how this particular project is built and what it will reject.

## Repository at a glance

- HarmonyOS NEXT app on SDK API 26: ArkTS + ArkUI, Stage model, one `entry` HAP,
  a `VpnExtensionAbility`, and a NAPI bridge to the ClashMeta Go core.
- App identity lives in `AppScope/app.json5`; signing material is deliberately
  absent from Git, so a locally signed HAP is required to install.
- There is no unit-test target and no configured linter. The build is the gate.

## Before you change code

Load the project skill, it encodes conventions this repository already paid for:

- [`.agents/skills/harmonyos-arkui/SKILL.md`](.agents/skills/harmonyos-arkui/SKILL.md)
  — workflow, hard rules, verification.
- `references/arkts-restrictions.md` — syntax ArkTS rejects, state-decorator
  selection.
- `references/semantic-ui.md` — page structure, accessibility, token rules.
- [`.agents/skills/harmony-next/SKILL.md`](.agents/skills/harmony-next/SKILL.md)
  — HarmonyOS API lookup plus generic upstream guides, templates and IDE/emulator
  playbooks. Read it when the missing piece is a signature, a component
  attribute, a permission, a since-version, or a platform concept/workflow,
  instead of answering from memory. The API subset vendors only the modules
  `entry/` imports and the components it renders; the rest of the upstream
  library stays out of Git and syncs into the ignored `references/library/` on
  demand:
  `pwsh -File .agents/skills/harmony-next/scripts/sync-references.ps1 -Status`.
  `-Vendored` restores the vendored set, `-Pattern` pulls one area. Three Python
  3 wrappers back the emulator/CLI/evidence playbooks; they are optional helpers,
  not the build gate.

The skill is adapted from the `harmonyos-app` skill (majiayu000/claude-arsenal,
MIT) and `harmony-arkts` (Mindrally/skills, Apache-2.0), plus Huawei's ArkTS
restricted-syntax list. Keep future edits project-specific rather than growing a
second copy of the platform manual.

## Where things live

Only the non-obvious parts; do not duplicate this into a file tree.

- `pages/Index.ets` — the single page. Owns the `NavPathStack`, the four tabs,
  the theme palette and the splash overlay lifetime.
- `views/` — tab bodies, sheets and overlays; `common/` — `I18n` (`t`, `tList`,
  `syncLanguage`), `FlTheme` (`ThemePalette`, `palette(isDark, pureBlack, seed)`),
  `FlGlyphs`, `SystemBar`, `Constants`.
- `store/AppStateStore` — singleton state, `isEffectiveDark()`, `getContext()`.
  `core/VpnController` is the only path from UI to the VPN and the Go core.
- `entryability/EntryAbility` — window, system bars, language sync, alternate
  icon. `vpnability/FlClashVpnAbility` — the extension process.
- Resources: `entry/src/main/resources/{base,dark}` and `AppScope/resources`.
  Any colour or media key the UI references must exist in both qualifiers.
- Icons and splash art are generated, not drawn by hand:
  `output_icons/make_squircle_icons.py`, `output_icons/make_splash_assets.py`.

## Build and verify

Core library, only when something under `core/` changed:

```powershell
.\ohos\scripts\build_core.ps1 -SdkHome "F:\Program Files\Huawei\DevEco Studio\sdk"
```

HAP, from `ohos/`:

```powershell
& 'F:\Program Files\Huawei\DevEco Studio\tools\node\node.exe' `
  'F:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js' `
  --mode module -p module=entry@default -p product=default `
  -p requiredDeviceType=phone assembleHap `
  --analyze=normal --parallel --incremental --daemon
```

- Success means `BUILD SUCCESSFUL` in this working tree; anything else is a
  failure to report, not a detail to omit.
- Known and accepted warnings: `This API is unavailable to 2in1` from
  `EntryAbility.ets` and `SystemBar.ets` (phone product only).
- Nothing else verifies behaviour: with no test target, state plainly what was
  checked by building and what still needs a device.

## UI must be semantic

Applies to every new or restructured screen:

- Regions are named builders or components by role — `HeaderSection`,
  `StatusSection`, `ListSection`, `EmptySection`, `FooterSection` — not anonymous
  nesting.
- Code order equals reading order; no absolute offsets or negative margins to
  fake layout; container nesting stays at or under four levels.
- Icon-only controls carry `accessibilityText` from the dictionary and stay at
  least 44vp square; decorative art sets `accessibilityLevel('no')`.
- Loading, empty, error and ready states each have a named builder, so no region
  ever renders as an unexplained blank.
- Spacing, radius and colour come from `FlTheme` / `ThemePalette`; a literal hex
  in a view means a token is missing.
- Lists use `List` + `LazyForEach` with a stable key generator.

`references/semantic-ui.md` holds the skeleton and the review checklist.

## Text, colour and window

- Every user-visible string goes through `t()` / `tList()`; `zh`, `en`, `ja`,
  `ko` stay in sync, unknown locales fall back to English, and language is
  re-read from `getPreferredLanguageList()` after configuration changes.
- Never compare translated strings to branch logic; use an enum or a numeric
  state instead.
- Colours only from `ThemePalette` / `FlTheme`. Dark mode and `pureBlack` are both
  supported and must be checked.
- Status bar, navigation indicator and splash colouring are owned by
  `EntryAbility` + `common/SystemBar.ets` + the `start_window_background` /
  `splash_background` keys in `element/color.json`. Do not set window properties
  from inside a view.

## Commit messages

Follow [Conventional Commits 1.0.0](https://www.conventionalcommits.org/).

```text
<type>(<scope>)!: <subject>

<body>

<footer>
```

- **Language: English only.** No Chinese, Japanese or Korean anywhere in the
  message, including the body, bullet points and footers.
- **Subject line**: imperative mood, lowercase first letter, no trailing period,
  at most 72 characters, no emoji. Describe the effect ("drop the splash blur"),
  not the activity ("worked on splash").
- **One logical change per commit.** If the subject needs the word "and" to stay
  honest, split the commit.
- **Body**: optional but preferred for anything non-obvious. Wrap at 72 columns.
  Use `-` bullets when listing several changes. Explain *why*, not *how* — the
  diff already shows the how.
- **Footer**: reference issues with `Refs: #123` / `Closes: #123`; mark
  incompatible changes with `BREAKING CHANGE: <what breaks and how to migrate>`.
- **No attribution trailers.** Do not add `Co-authored-by`, `Generated-by`,
  `Signed-off-by` or "written by an AI" notes.

### Types

| Type       | Use for                                                                 |
| ---------- | ----------------------------------------------------------------------- |
| `feat`     | A user-visible capability that did not exist before                      |
| `fix`      | A defect fix in behaviour, not in tooling output                        |
| `style`    | Formatting, whitespace, colour tokens, icon or visual polish — no logic |
| `refactor` | Restructuring that keeps behaviour identical                            |
| `perf`     | Measurably faster or lighter rendering, startup or I/O                  |
| `build`    | hvigor, CMake, NAPI, dependency or packaging changes                    |
| `ci`       | Automation and workflow changes                                         |
| `docs`     | Documentation only                                                      |
| `test`     | Tests only                                                              |
| `chore`    | Maintenance that fits nowhere else (version bumps, ignore rules)        |
| `revert`   | Reverting a previous commit, quoting the reverted hash in the body      |

Use `!` after the type or scope only for real incompatibilities, and always pair
it with a `BREAKING CHANGE:` footer.

### Scopes

Keep scopes short, lowercase and stable. The ones used in this project:

`app` (EntryAbility and window/ability plumbing) · `ui` (pages and views) ·
`theme` (colours, materials, typography) · `i18n` (dictionaries and language
detection) · `vpn` (VpnExtensionAbility and the core bridge) · `core` (Go/NAPI
sources) · `icons` · `splash` · `build` · `deps` · `docs` · `agents` (this file
and the skill).

Omit the scope when a change genuinely spans the whole project.

### Examples

```text
feat(i18n): follow the system language across zh/en/ja/ko

Read the preferred language in EntryAbility and in the VPN ability so profile
names and status text stay translated after a configuration update. Unknown
locales fall back to English.

style(theme): remove the ambient glow and use #F7F7FA for page bottoms
```

## Staging and committing

- Commit **only** what the task touched. Review `git status` and
  `git diff --cached` before committing; never `git add -A`, `git add .` or
  `git commit -a` to sweep up unrelated edits.
- Never commit build output, `oh_modules/`, `.hvigor/`, generated `.so` core
  libraries, keystores, signing profiles or credentials. `.gitignore` already
  covers these — if something leaks through, fix the ignore rule in the same
  commit instead of force-adding.
- Do not stage or commit files that belong to the user's unfinished work, and do
  not reformat untouched files inside a feature commit.
- A commit message must describe what is actually inside it. If the staged set
  turns out broader or narrower than intended, adjust the staging or the message
  before committing — never claim work the commit does not contain.
- Keep the working tree clean afterwards; if anything is left over, say so
  explicitly instead of committing it silently.

## History and remotes

- Amend or squash only unpublished commits, or when the user explicitly asks.
- Force-push (`--force-with-lease`, never bare `--force`) only on request, and
  only to `master` of `origin` in this repository.
- Never rewrite history that already exists on the remote without being asked,
  and never push to a branch other than the one the user is working on.

## Pull requests and reviews

- Subject of the PR matches the dominant commit type.
- Body states the user-visible change, the verification performed, and any
  follow-up left open.
- One reviewable topic per PR; unrelated clean-ups go to their own branch.
