# FlClash-for-Harmony

> Languages: **English** | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | [한국어](README.ko.md)

| Dark mode icon | Light mode icon |
| :---: | :---: |
| <img src="AppScope/resources/base/media/app_icon.png" width="160" alt="FlClash-for-Harmony dark icon"> | <img src="AppScope/resources/base/media/app_icon_light.png" width="160" alt="FlClash-for-Harmony light icon"> |

FlClash-for-Harmony is a native HarmonyOS NEXT client for FlClash. It is not a cross-platform shell: the UI, abilities, and VPN service are written directly against HarmonyOS kits, and the ClashMeta Go core is reached through an NAPI bridge.

- Platform: HarmonyOS NEXT, SDK API 26 / HarmonyOS 26.0.0.
- Stack: ArkTS + ArkUI + Stage model + `VpnExtensionAbility` + CMake/NAPI.
- License: GPL-3.0 (see `oh-package.json5`).

## Features

- **Native VPN tunnel**: creates a TUN through `VpnExtensionAbility`, passes the socket protector callback to the Go core, and supports the API 26 authorization flow and runtime observation.
- **Profile management**: import URL subscriptions, local files, YAML text, or clipboard content; switch, update, and delete profiles; remember per-group node selections.
- **Proxy control**: policy-group tabs or grouped lists, node latency tests, sorting by latency or name, hiding timed-out nodes, and card size switching.
- **Dashboard**: live traffic, uptime, egress information, outbound mode, service connectivity checks, profile switching, memory details, and an editable card layout.
- **Toolbox**: request tracing, GEOIP/GEOSITE resources, logs, themes, per-app access control, backup and restore, advanced network settings, general settings, developer diagnostics, and an About page.
- **Dark and light themes**: in-app colors, the system start window, the splash animation, and the launcher icon all follow the color mode. Dark mode keeps the black icon; light mode uses a white-background icon.
- **Local data**: profiles, rule data, and node selections are stored in the app sandbox and are not written to the system VPN profile list.

## Icons and splash screen

Icons and the splash screen follow the color mode: dark mode keeps the existing black icon and dark gradient splash; light mode only inverts the neutral background to white, keeps the purple-blue artwork, and changes the white ring to black for visibility.

| Purpose | Dark resource | Light resource |
| :--- | :--- | :--- |
| Default launcher icon | `AppScope/resources/base/media/app_icon.png` | `AppScope/resources/base/media/app_icon_light.png` (alternate icon) |
| Entry icon | `entry/src/main/resources/dark/media/app_icon.png` | `entry/src/main/resources/base/media/app_icon.png` |
| Splash foreground | `entry/src/main/resources/dark/media/splash_icon.png` | `entry/src/main/resources/base/media/splash_icon.png` |
| Start-window background | `entry/src/main/resources/dark/element/color.json` | `entry/src/main/resources/base/element/color.json` |

The launcher icon switches on API 26 through `bundleManager.setAlternateIcon`: dark mode clears the alternate icon and returns to the default black icon; light mode enables the `light` alternate icon. The splash gradient is driven by `$r('app.color.splash_background_*')`, with resource qualifiers selecting the light or dark palette.

## Directory structure

```text
ohos/
├── AppScope/                        App-level config, icon, and label
│   ├── app.json5                    Bundle name, version, default icon, alternateIcons
│   └── resources/                   App-level base/dark resources
├── build-profile.json5              Project build config (API 26 / HarmonyOS 26.0.0)
├── hvigorfile.ts                    Project hvigor script
├── hvigor/hvigor-config.json5       hvigor settings
├── oh-package.json5                 Package info, version, and license
├── scripts/build_core.ps1           Cross-compile the OpenHarmony arm64 Go core
└── entry/                           Main HAP module
    ├── build-profile.json5          Module build config
    ├── hvigorfile.ts                Module hvigor script
    ├── obfuscation-rules.txt        Release obfuscation rules
    └── src/main/
        ├── module.json5             Abilities, VPN extension, and permissions
        ├── cpp/                     NAPI C++ bridge and type declarations
        │   ├── CMakeLists.txt
        │   ├── napi_init.cpp        Exposes invokeMethod
        │   └── types/libflclashcore/
        ├── ets/
        │   ├── entryability/        EntryAbility (UI entry)
        │   ├── vpnability/          FlClashVpnAbility (VPN extension)
        │   ├── common/              Constants, theme, glyphs, and events
        │   ├── model/               Data models
        │   ├── core/                CoreBridge, ProfileManager, VpnController
        │   ├── store/               Observable app state
        │   ├── views/               Pages and components
        │   └── pages/Index.ets      Bottom navigation and page assembly
        └── resources/               Strings, colors, icons, routes, and data files
```

## Quick start

### Requirements

- DevEco Studio with the HarmonyOS SDK API 26 (HarmonyOS 26.0.0).
- A working hvigor command-line tool (bundled with DevEco Studio).
- To rebuild the Go core, additionally:
  - the `core/Clash.Meta` submodule (FlClash fork) in the full FlClash workspace;
  - a HarmonyOS Go fork that supports `openharmony/arm64`. Stock Go produces `initial-exec` TLS relocations that HarmonyOS musl refuses when the library is `dlopen`ed.

### Preparing the Go core

This repository already contains a prebuilt `entry/libs/arm64-v8a/libflclash_core.so`, so a normal build can use it directly. To rebuild from source, place this repository as the `ohos/` directory of the full FlClash workspace and run from the workspace root:

```powershell
./ohos/scripts/build_core.ps1 -SdkHome "$env:DEVECO_SDK_HOME"
```

If Go is not on `PATH`, use `-GoBin` to point to the HarmonyOS Go fork. The script checks the `openharmony/arm64` target, invokes the OHOS clang/sysroot, and uses `llvm-readelf` to reject `initial-exec` TLS relocations. The output overwrites `entry/libs/arm64-v8a/libflclash_core.so`; commit the updated library after rebuilding.

### Building the HAP

From `ohos/`:

```bash
hvigorw --mode module -p module=entry@default -p product=default -p requiredDeviceType=phone assembleHap
```

If `hvigorw` is not on `PATH`, call the script bundled with DevEco Studio:

```bash
node <DevEco Studio>/tools/hvigor/bin/hvigorw.js \
  --mode module -p module=entry@default -p product=default \
  -p requiredDeviceType=phone assembleHap
```

In some managed environments the hvigor daemon is blocked; append `--no-daemon` in that case.

The output is `entry/build/default/outputs/default/entry-default-unsigned.hap`. Sign it with DevEco Studio's automatic debug signing, or configure AppGallery Connect signing materials in `build-profile.json5`; signing configuration is not stored in Git.

## Operation guide

### 1. Launch and VPN

1. The splash animation appears first, followed by the dashboard.
2. Tap the start button on the dashboard. The API 26 VPN consent dialog appears; after confirmation the status changes from `STARTING` to `RUNNING`.
3. Tap the button again to stop. If the core fails, the dashboard shows an error category: profile problem or software error.
4. The top status area shows the egress probe result, uptime, and carrier/ASN. Developer mode adds egress diagnostics and GC.

### 2. Profiles

1. Open the Profiles tab and tap `+` in the upper-right corner to add a profile.
2. Import by URL, text, or file; clipboard content can also be recognized as a subscription link or YAML.
3. Use “More” on a profile card to set it as current, edit YAML, update a remote subscription, copy the subscription link, or delete it.
4. The card sync button updates a single subscription; the top sync button updates all subscriptions, and the sort button reorders profiles.

### 3. Proxies

1. Open the Proxies tab. Top tabs switch policy groups; the settings button switches between tab and grouped-list views, changes sorting and card size, and enables “Hide timed-out nodes”.
2. Tap a node card to select it; tap its latency label to test only that node.
3. Pull down the list or tap the bolt button to test a whole group; the locate button scrolls to the currently selected node.
4. Untested latency shows a bolt icon; timeouts show “Timeout”. Tested results are not overwritten by background snapshots.

### 4. Dashboard

1. Tap the edit button in the upper-right corner to enter edit mode, hide or restore cards, and tap “Done” when finished.
2. View live speed, outbound mode, current profile, proxy-group summary, intranet IP, and core memory.
3. The service connectivity card checks multiple common services at once; the profile card switches profiles quickly; the memory card shows detailed usage.

### 5. Tools

- **Requests**: live connection tracing, matched rules, and connection management.
- **Resources**: GEOIP / GEOSITE databases and external rule sets.
- **Logs**: live core logs with level filtering.
- **Settings**: themes (follow system/light/dark, pure black, accent color, liquid glass), per-app access control, backup and restore, advanced network settings, general settings, disclaimer, developer mode, and the About page.

### 6. Theme and icon

1. Open Tools → Theme and choose Follow system, Light, or Dark.
2. Changing the color mode syncs in-app colors, the start window, the splash gradient, and the launcher icon.
3. Dark mode uses the black icon; light mode uses the white-background icon. The artwork itself stays the same.

## Code and source references

- **Go core**: the FlClash fork of ClashMeta / mihomo, located at `core/Clash.Meta` in the full workspace. This repository calls it through `entry/src/main/cpp/napi_init.cpp` and `entry/src/main/ets/core/CoreBridge.ets`. Upstream projects: <https://github.com/MetaCubeX/mihomo>, <https://github.com/chen08209/Clash.Meta>.
- **Main project**: the FlClash desktop and Android clients, which provide the product definition, icon base, and cross-platform design conventions: <https://github.com/chen08209/FlClash>.
- **Icon design**: based on the FlClash geometric mark (two purple-blue diagonal capsules plus a sky-blue dot), combined with a HarmonyOS superellipse container, spatial lighting, and a blue bar. Design notes are in `APP_ICON_DESIGN.md` and `DEVELOPMENT.md`.
- **System capabilities**: HarmonyOS SDK / ArkUI / ArkTS, Ability Kit, Network Kit, ArkTS Kit, Performance Analysis Kit, Core File Kit, plus API 26 immersive materials and `setAlternateIcon`.
- **Data files**: `GEOIP.metadb`, `GEOSITE.dat`, and `cacert.pem` under `entry/src/main/resources/rawfile/` come from the mihomo/Clash ecosystem rule data and CA certificate collections.

## Acknowledgments

- Thanks to [mihomo](https://github.com/MetaCubeX/mihomo) and the ClashMeta community for a stable, extensible proxy core.
- Thanks to the [FlClash](https://github.com/chen08209/FlClash) main project and its contributors; this port follows its product design and core build conventions.
- Thanks to the Huawei HarmonyOS / OpenHarmony documentation and community for references on ArkUI immersive materials, the VPN extension, and light/dark resource adaptation.
- Thanks to everyone who installed the app on a real device and helped verify VPN authorization, TUN setup, and theme switching.

## License

This project is distributed under the GPL-3.0 license; see `oh-package.json5`. Upstream cores and data files follow their original licenses.
