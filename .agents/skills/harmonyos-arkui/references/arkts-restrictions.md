# ArkTS restrictions and state selection

Reference for `.ets` code in `ohos/`. Source of truth: the ArkTS specification and
Huawei's "ArkTS restricted syntax" list; the items below are the ones that
actually bite when porting TypeScript habits.

## Syntax ArkTS rejects

### Types

- No `any`, no `unknown` followed by an assertion.
- No structural typing shortcuts: declare `interface` or `class`, not object
  literal types, for anything crossing a component or module boundary.
- No constructor types — use an arrow-function type alias:

  ```ts
  type Handler = (value: string) => void;   // correct
  ```

- No call signatures inside interfaces; use a type alias for the function shape.
- Arrays are `T[]`; prefer it over `Array<T>`.
- Dynamic keys need `Record<string, T>`, not `obj[key]` on a plain object.

### Declarations

- `let` for variables, `const` for constants. No `var`.
- One declaration per statement; no `let a = 1, b = 2;`.
- Class fields are declared in the class body, never inside the constructor.
- No `#private` fields — use the `private` keyword.
- Fully uppercase with underscores for constants (`MAX_PAGE_SIZE`); boolean names
  take `is` / `has` / `can` / `should`.

### Functions

- No function expressions (`function () {}`); use arrow functions.
- No nested function declarations; inline arrow functions are fine.
- No generator functions (`function*`); use `async` / `await`.
- No `this` inside standalone functions or static methods.
- No function properties on declarations; use static methods on a class.

### Statements and modules

- No `with`, no `for...in` over objects (use `for...of` with `Object.keys`).
- No destructuring — not in declarations, parameters or assignments. Write
  `const name = user.name;`.
- No namespace merging, no ambient module declarations, no `require`,
  no `module.exports`, no `globalThis`.
- No side-effect imports (`import 'x'`); use dynamic `import('x')` when needed.
- No `import type`, no `import * as ns` for project modules (a `@kit.*` kit
  import is the supported form).
- No circular imports between `common/`, `views/` and `store/`.
- Always import system modules through a kit: `@kit.ArkUI`, `@kit.AbilityKit`,
  `@kit.BasicServicesKit`, `@kit.PerformanceAnalysisKit`. `@ohos.*` is deprecated
  at the API 26 baseline of this project.

### Errors

- `throw` only `Error` or a subclass. `throw 'text'` does not compile.
- When re-throwing a caught `BusinessError`, cast explicitly:
  `throw error as Error`.
- Custom failures extend `Error` and keep a readable `message`.

## State selection

| Need | Decorator |
| --- | --- |
| State owned by this component | `@State` |
| One-way value from parent | `@Prop` |
| Two-way shared with parent | `@Link` |
| Ancestor-to-descendant without prop drilling | `@Provide` / `@Consume` |
| Global application state | `AppStorage` (`@StorageLink` / `@StorageProp`) |
| Persisted preference | `PersistentStorage` |
| Nested object that must be observed | `@Observed` class + `@ObjectLink` |
| Side effect when a prop changes | `@Watch('handler')` on the decorated field |

Rules that follow from the table:

- Assign a new object or array; never mutate a nested field in place, or the
  framework will not invalidate the component.
- `@Watch` handlers run synchronously during the update; keep them cheap and free
  of I/O.
- A `@Prop` with a default value must not call a function that reads global state
  at construction time — compute it in `aboutToAppear` instead.
- `@Builder` methods that receive objects should take them by value; capturing
  `this` state inside a builder that outlives the component leaks.

## Component skeleton

```ts
@Component
export struct StatusSection {
  @Prop title: string = '';          // inputs first
  @State expanded: boolean = false;  // local state second

  aboutToAppear(): void { /* start subscriptions */ }
  aboutToDisappear(): void { /* release timers, listeners */ }

  private toggle(): void { this.expanded = !this.expanded; }

  build() { /* declarative layout only */ }
}
```

`build()` last, no branching on translated text, no heavy computation, no
`await` — start async work in lifecycle hooks or event handlers.
