---
name: harmonyos-arkui
description: HarmonyOS NEXT (API 26) app development for the FlClash ohos/ project with ArkTS, ArkUI, Stage model and VpnExtensionAbility. Use when creating or editing .ets pages, components, state, resources, abilities, window/system bar code, theme tokens, i18n text or icon/splash assets in this repository.
metadata:
  project: flclash-for-harmony
  version: "1.0.0"
  adapted-from: harmonyos-app (majiayu000/claude-arsenal, MIT), harmony-arkts (Mindrally/skills, Apache-2.0), Huawei ArkTS restricted-syntax list
---

# HarmonyOS development in this repository

Load this skill before touching any `.ets` file, any file under
`entry/src/main/resources/`, or `AppScope/`. It encodes the parts of HarmonyOS
NEXT development that this project has already paid for once — the syntax traps,
the resource rules, and the UI structure we agree to keep.

## Read order

1. `AGENTS.md` — repository contract, build commands, commit rules.
2. This file — workflow, hard rules, verification.
3. `references/arkts-restrictions.md` — the syntax that ArkTS rejects, plus the
   state-decorator selection table. Read it before writing a new component.
4. `references/semantic-ui.md` — section structure, accessibility and token
   rules. Read it before writing or restructuring a page.

## Workflow

1. **Locate the layer.** Pages live in `pages/`, reusable UI in `views/`, shared
   primitives in `common/`, state in `store/AppStateStore`, device/OS access in
   `core/`, abilities in `entryability/` and `vpnability/`. UI never talks to
   the Go core directly; it goes through `VpnController` or the store.
2. **Sketch the semantic structure first.** Name the sections of the screen in
   user terms (header, status, actions, list, footer) before writing widgets.
   Each section becomes a `@Builder` or a child `@Component` with that role name.
3. **Implement with typed state.** Declare state, then lifecycle hooks, then
   `build()` last. Compute derived values in getters or a state-sync method, not
   inside `build()`.
4. **Wire text and colour through tokens.** Every user-visible string goes
   through `t()` / `tList()`; every colour through `ThemePalette` or `FlTheme`
   constants. Raw `'#RRGGBB'` in a view is a defect unless it is an icon asset
   colour that cannot be themed.
5. **Add the resource to both qualifiers.** `base/` and `dark/` must both exist
   for any colour or media key referenced by the UI.
6. **Verify.** Run `assembleHap` (command in `AGENTS.md`). It must end with
   `BUILD SUCCESSFUL`; report any new warning instead of ignoring it.
7. **Report** what changed in terms of user-visible effect, and whether the
   build was verified.

## Hard rules

Violating any of these blocks the change, not just the review.

| Rule | Why it matters here |
| --- | --- |
| No `any`, no `unknown` + assertion, no dynamic property access | ArkTS rejects them; `Record<string, T>` is the supported escape hatch |
| No `var`, no `with`, no `for...in`, no destructuring, no function expressions, no generator functions, no `#private`, no CommonJS, no `globalThis`, no `import type`, no `import * as` | Compile errors; many are hit by habit from TypeScript |
| Function types must be arrow-function aliases; class fields declared in the class body, not the constructor | ArkTS parser limitations |
| `throw` only `Error` or a subclass; re-throw a caught `BusinessError` with `throw error as Error` | Type checker rejects other values |
| Update `@State` immutably (`this.x = { ...this.x, ... }`, `[...arr, item]`) | Direct nested mutation does not re-render |
| Extract anything longer than a screenful into a `@Component` or `@Builder` | Keeps `build()` declarative and diffable |
| Lists use `List` + `LazyForEach` with a stable key generator; `cachedCount` set | Avoids full rebuilds and frame drops |
| No I/O, no network, no synchronous heavy work inside `build()` or a getter | Runs on the UI thread every frame |
| Resource imports use `@kit.*` (`@kit.ArkUI`, `@kit.AbilityKit`, `@kit.BasicServicesKit`); `@ohos.*` is deprecated | API 26 baseline |
| Window, system bar and immersive behaviour go through `common/SystemBar.ets` and `EntryAbility`, never ad-hoc `window` calls inside a view | One owner for status bar colour, otherwise the splash and page disagree |
| Never compare translated strings to make a decision | Dictionaries change; use an enum or numeric state |
| Never shadow `t()` with a loop variable | `for (const t of items)` breaks every `t('key')` in that scope |

## Semantic UI contract

A page is semantic when a reader can name every region without reading its
styles, and when assistive tech can describe every control. In practice:

- Regions are `Row`/`Column` containers named by role: `HeaderSection`,
  `StatusSection`, `ActionSection`, `ListSection`, `FooterSection`. Nesting stays
  under four levels; deeper nesting means a missing component boundary.
- Order in `build()` is the reading order. Do not fake layout with negative
  margins or absolute offsets.
- Icon-only controls carry `accessibilityText` from the dictionary and stay at
  least 44vp square. Decorative images use `accessibilityLevel('no')`.
- Text comes from `t()`; numbers are formatted with the unit the locale expects.
- Spacing, radius and colour come from `FlTheme` / `ThemePalette`; a literal is a
  smell that the token list is missing an entry.
- States are explicit: loading, empty, error and ready each have a named
  sub-builder, so the screen never renders a blank region.

Details, examples and the review checklist: `references/semantic-ui.md`.

## Verification checklist

- [ ] `assembleHap` ends with `BUILD SUCCESSFUL` in this working tree.
- [ ] No new ArkTS warning; existing `2in1` availability warnings are known.
- [ ] Every new string exists for `zh`, `en`, `ja`, `ko`.
- [ ] Every new colour/media key exists in `base/` and `dark/`.
- [ ] Dark mode and `pureBlack` both render correctly.
- [ ] Splash still shows the plate background with a centred mark.
- [ ] No `any`, no raw hex in views, no string comparison for state.
