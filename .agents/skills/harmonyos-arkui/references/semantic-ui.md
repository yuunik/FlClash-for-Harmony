# Semantic page structure

Reference for any screen in `pages/` or `views/`. "Semantic" here means the
structure names what each region *is*, and assistive technology can describe
every control — not that the markup uses a particular container.

## The contract

1. **One screen = named regions.** A page reads as a list of roles: header,
   status, primary action, list, footer. Each role is a `@Builder` or a child
   `@Component` named after it (`HeaderSection`, `StatusSection`, `ListSection`).
2. **Order is reading order.** The sequence of children in `build()` is the order
   a screen reader and a human traverse. Layout hacks that reorder visually
   (negative margins, absolute offsets, `zIndex` shuffles) are defects.
3. **Depth is bounded.** Four container levels is the ceiling. Deeper means a
   missing component or builder boundary, not a styling problem.
4. **Every control has a name.** Buttons with only an icon set
   `accessibilityText` from the dictionary; decorative images set
   `accessibilityLevel('no')`; touch targets stay at least 44vp square.
5. **State is explicit.** Loading, empty, error and ready each have a named
   builder. No region is allowed to render as an unexplained blank.
6. **Tokens, not literals.** Spacing, corner radius and colour come from
   `FlTheme` constants or the `ThemePalette` (`palette.page`, `palette.card`,
   `palette.onSurface`, …). A raw `'#RRGGBB'` or `12` in a view means a token is
   missing.
7. **Text is translated at the call site.** `t('dashboard.title')`, `tList([...])`
   for lists of labels. Never branch on the returned string.

## Skeleton

```ts
@Component
export struct ProfilesView {
  @Prop palette: ThemePalette;
  @State state: LoadState = LoadState.Loading;

  @Builder
  HeaderSection() {
    Row() {
      Text(t('profiles.title'))
        .fontSize(22)
        .fontColor(this.palette.onSurface)
      Blank()
      Text(`${this.count}`)
        .fontColor(this.palette.onSurfaceVariant)
    }
    .width('100%')
    .height(56)
    .padding({ left: 20, right: 20 })
  }

  @Builder
  EmptySection() {
    Column() {
      FlGlyph({ name: GlyphName.Folder })
        .accessibilityLevel('no')
      Text(t('profiles.empty'))
        .fontColor(this.palette.onSurfaceVariant)
    }
    .justifyContent(FlexAlign.Center)
    .layoutWeight(1)
  }

  @Builder
  ListSection() {
    List({ space: 10 }) {
      ForEach(this.profiles, (item: Profile) => {
        ListItem() { ProfileCard({ palette: this.palette, profile: item }) }
      }, (item: Profile) => item.id)
    }
    .layoutWeight(1)
    .cachedCount(4)
    .scrollBar(BarState.Off)
  }

  build() {
    Column() {
      this.HeaderSection()
      if (this.state === LoadState.Empty) {
        this.EmptySection()
      } else {
        this.ListSection()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.palette.page)
  }
}
```

## Accessibility details

| Element | Attribute |
| --- | --- |
| Icon-only button | `.accessibilityText(t('action.refresh'))` |
| Toggle with a state | `.accessibilityDescription(label)` + update the label on flip |
| Decorative background/image | `.accessibilityLevel('no')` |
| Dense row that acts as one control | `.accessibilityGroup(true)` on the row |
| Sheet or dialog | Title `Text` first in the tree, so the announcement starts with it |

## Naming

- Components and builders: `PascalCase` with the role suffix `Section`,
  `Card`, `Row`, `Sheet`, `Overlay`.
- Handlers: verb first — `handleSelect`, `applyTheme`, `toggleService`.
- State fields: noun, no Hungarian prefix; booleans take `is` / `has` / `can`.
- Resource keys: `<area>.<element>` — `profiles.empty`, `vpn.connected`.

## Review checklist

- [ ] Every region of the screen is a named builder or component.
- [ ] Reading order in code equals visual order on screen.
- [ ] Container nesting ≤ 4 levels.
- [ ] Every icon-only control has `accessibilityText`; decorative art has
      `accessibilityLevel('no')`.
- [ ] Loading / empty / error / ready are all handled by named builders.
- [ ] No literal colour, radius or spacing that duplicates a `FlTheme` token.
- [ ] Every string comes from `t()`; no concatenated sentence fragments that
      cannot be translated.
- [ ] Layout still holds at 320vp width and in dark + `pureBlack` themes.
