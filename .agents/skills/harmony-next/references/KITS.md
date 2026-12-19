# HarmonyOS Kit navigation

Purpose: identify the kit first, then hit a document path in the index. Do not
look for exact file paths in this file.

Paths below are relative to this `references/` directory; they may live in the
vendored subset or in `library/` after a sync.

## How to use (progressive disclosure)

1. Pick the kit from the tables below; note its keywords and module prefix.
2. Hit a path in `INDEX.md` — the whole library catalog; `LOCAL.md` lists the
   files this project actually vendors.
3. Open the one to three `.md` files you hit; stop there.

## Kits this repository actually imports

`entry/src/main/ets/` imports these kits today. Start here before the full list.

| Kit | Import | Typical question | Keywords |
| --- | --- | --- | --- |
| AbilityKit | `@kit.AbilityKit` | ability lifecycle, context, Want, window ownership | `UIAbility` `AbilityStage` `Context` `Want` `VpnExtensionAbility` |
| ArkUI | `@kit.ArkUI` | component, attribute, state, animation, dialog | `@Entry` `@Component` `build()` `LazyForEach` `UIContext` |
| ArkTS | `@kit.ArkTS` | containers, `util`, taskpool, worker, JSON | `TaskPool` `Worker` `sendable` `collections` `@arkts.` |
| ArkData | `@kit.ArkData` | preferences, RDB, UDMF | `Preferences` `rdb` `distributed` |
| BasicServicesKit | `@kit.BasicServicesKit` | common events, system time, process | `commonEvent` `systemDateTime` `process` |
| NetworkKit | `@kit.NetworkKit` | connection state, http, socket, VPN | `@ohos.net.` `http` `socket` `vpn` |
| CoreFileKit | `@kit.CoreFileKit` | file and directory access | `@ohos.file.fs` `fs.` |
| LocalizationKit | `@kit.LocalizationKit` | i18n, language, resources | `@ohos.i18n` `resourceManager` `Configuration` |
| PerformanceAnalysisKit | `@kit.PerformanceAnalysisKit` | logging and fault events | `hilog` `faultLogger` `HiAppEvent` |

Module prefixes for those kits: `@ohos.app.ability.`, `@ohos.arkui.`,
`@ohos.data.`, `@ohos.net.`, `@ohos.file.`, `@ohos.i18n`, `@ohos.resourceManager`,
`@ohos.hilog`, `@ohos.util`, `@ohos.taskpool`, `@ohos.worker`.

## Other kits, when the task leaves this app

- **ArkWeb** — `@ohos.web.webview`, `Web` component. Keywords: `Web` `webview` `CDP`.
- **NotificationKit / BasicServicesKit** — `@ohos.notificationManager`, `@ohos.commonEventManager`.
- **MediaKit / ImageKit / CameraKit** — `@ohos.multimedia.`, `@ohos.multimedia.image`.
- **Graphics** — `@ohos.graphics.`, `Canvas`, `drawing`.
- **Security** — `@ohos.abilityAccessCtrl` (permissions), `@ohos.security.` (huks, cert).
- **NDK** — `ndkGuides/NDK开发与Node-API指南.md`, `topics/**/*.h.md`, `templates/ndk-rust-ui/`.
- **Publishing / testing / multi-device** — `publishing/`, `testing/`, `multiDevice/`, `continuation/`.
- **Scaffold / fixtures** — `quickStart/ets/minimal-project-scaffold.md`, `templates/empty-ability-app/`.

## Search recipes

```powershell
$HN = Join-Path (git rev-parse --show-toplevel) '.agents/skills/harmony-next/references'

Select-String -Path "$HN\INDEX.md" -Pattern '(@ohos\.app\.ability\.|UIAbility|Want)' | Select-Object -First 10
Select-String -Path "$HN\INDEX.md" -Pattern '(@ohos\.net\.|socket|http)' | Select-Object -First 10
Select-String -Path "$HN\INDEX.md" -Pattern '(Node-API|napi|ContentSlot|NodeContent)' | Select-Object -First 10
Select-String -Path "$HN\INDEX.md" -Pattern '^ideGuides/' | Select-Object -First 20
```

## Kit name list (identification only)

AREngine · AVSessionKit · AbilityKit · AccessibilityKit · AccountKit · AdsKit ·
AgentFrameworkKit · AppGalleryKit · AppLinkingKit · ArkData · ArkGraphics2D ·
ArkGraphics3D · ArkTS · ArkUI · ArkWeb · AssetStoreKit · AudioKit ·
BackgroundTasksKit · BasicServicesKit · CalendarKit · CallServiceKit ·
CameraKit · CloudFoundationKit · ConnectivityKit · ContactsKit · CoreFileKit ·
CoreSpeechKit · CoreVisionKit · CryptoArchitectureKit · DataProtectionKit ·
DeviceCertificateKit · DistributedServiceKit · FormKit · GameServiceKit ·
IAPKit · IMEKit · IPCKit · ImageKit · InputKit · IntentsKit · LiveViewKit ·
LocalizationKit · LocationKit · MapKit · MediaKit · MediaLibraryKit ·
MultiDeviceKit · NetworkKit · NotificationKit · PerformanceAnalysisKit ·
PushKit · RemoteCommunicationKit · ScanKit · SensorServiceKit ·
ServiceCollaborationKit · ShareKit · SpeechKit · TelephonyKit · TestKit ·
UIDesignKit · UniversalKeystoreKit · UserAuthenticationKit · VisionKit ·
WeatherServiceKit
