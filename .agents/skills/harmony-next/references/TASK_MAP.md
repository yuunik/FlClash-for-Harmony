# Task-driven index

Start from the task, not the module name, when the kit is not obvious. Each task
lists the directory or kit to prefer and one `rg`/`Select-String` recipe against
`INDEX.md`. Paths are relative to this `references/` directory.

Only the pages this project vendors are on disk; the map below still names the
upstream layout. When a directory has no local copy, pull it with
`scripts/sync-references.ps1 -Pattern` instead of guessing. `LOCAL.md` is the
list of what is bundled today.

## UI and layout

- Kit: ArkUI • Directories: `JsEtsAPIReference/topics/components/`, `JsEtsAPIReference/topics/misc/`
- Keywords: `List` `Grid` `Tabs` `Navigation` `LazyForEach` `Column` `Stack` `@Component` `状态管理`
- Project conventions for the same work: `../../harmonyos-arkui/SKILL.md`

## State, context and app lifecycle

- Kit: AbilityKit, ArkUI
- Keywords: `UIAbility` `AbilityStage` `Context` `Want` `Configuration` `onConfigurationUpdate`
- Files: `JsEtsAPIReference/modules/ohos/@ohos.app.ability.*`, `topics/misc/生命周期.md`

## VPN extension and proxy core

- Kit: AbilityKit, NetworkKit, NDK
- Keywords: `VpnExtensionAbility` `vpnExtension` `net.vpn` `Node-API` `napi` `CMake`
- Files: `JsEtsAPIReference/modules/ohos/@ohos.app.ability.VpnExtensionAbility (三方VPN能力).md`,
  `@ohos.net.vpnExtension (VPN 增强管理).md`, `ndkGuides/NDK开发与Node-API指南.md`

## Network

- Kit: NetworkKit
- Keywords: `rcp` `http` `socket` `WebSocket` `connection` `net.`
- Directory: `JsEtsAPIReference/topics/networking/`

## Text, language and resources

- Kit: LocalizationKit, ArkUI resources
- Keywords: `i18n` `resourceManager` `Configuration` `$r(` `多语言` `plural`
- Files: `JsEtsAPIReference/modules/ohos/@ohos.i18n (国际化-I18n).md`,
  `@ohos.resourceManager (资源管理).md`, `JsEtsAPIReference/topics/misc/多语言支持.md`

## Data management

- Kit: ArkData
- Keywords: `Preferences` `rdb` `DataObject` `distributedData`
- Files: `JsEtsAPIReference/modules/ohos/@ohos.data.preferences (用户首选项).md`

## Window, display and system bars

- Keywords: `window` `display` `immersive` `statusBar` `safeArea` `屏幕`
- Files: `JsEtsAPIReference/topics/misc/窗口管理.md`, `屏幕管理.md`,
  `JsEtsAPIReference/modules/ohos/@ohos.display (屏幕属性).md`

## Media

- Kits: MediaKit, CameraKit, ImageKit
- Keywords: `Audio` `Video` `Camera` `Image`
- Directory: not vendored — sync `topics/media/` first

## Performance and optimisation

- Directory: `performanceAndStandards/`
- Keywords: `Profiler` `性能` `调优` `卡顿` `丢帧` `Jank` `FPS` `内存泄漏` `启动优化` `LazyForEach`

## IDE, toolchain and devices

- Directory: `ideGuides/`
- Keywords: `签名` `证书` `Profile` `模拟器` `真机` `调试` `断点` `日志` `HiLog` `命令行` `hdc` `ohpm` `hvigor`
- Files: `ideGuides/应用签名指南.md`, `ideGuides/调试与日志分析.md`,
  `ideGuides/命令行工具指南.md`, `ideGuides/运行与环境配置指南.md`,
  `ideGuides/DevEco模拟器私有接口与AI自动化.md`,
  `ideGuides/ArkWeb WebView CDP调试与字段到达证明.md`,
  `ideGuides/DevEco Studio IDE私有接口与AI自动化.md`,
  `ideGuides/AI辅助编程指南.md`

## App basics, architecture, multi-device

- Directories: `appBasics/`, `multiDevice/`, `continuation/`, `quickStart/`
- Keywords: `HAP` `HAR` `HSP` `Stage模型` `ExtensionAbility` `并发` `TaskPool` `Worker`
  `自适应` `响应式` `断点` `栅格` `自由流转` `跨端迁移`

## NDK and native

- Directory: `ndkGuides/`, `JsEtsAPIReference/topics/` (`*/*.h.md`)
- Keywords: `NDK` `Node-API` `napi` `ContentSlot` `NodeContent` `C++` `CMake` `Rust` `FFI`

## Publishing and testing

- Directories: `publishing/`, `testing/`
- Keywords: `AppGallery` `AGC` `上架` `审核` `Hypium` `单元测试` `UI测试` `Mock`

## API level and compatibility

- Keywords: `since` `deprecated` `版本兼容` `API 26`
- Files: `harmonyos-releases/api-26-release.md`, `JsEtsAPIReference/topics/misc/版本兼容适配.md`
