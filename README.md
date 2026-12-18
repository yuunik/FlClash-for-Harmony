# FlClash HarmonyOS (native)

A native HarmonyOS NEXT client for FlClash, built with ArkTS, ArkUI and the
Stage model. It is not a cross-platform shell: the UI, abilities and the VPN
service are written against HarmonyOS kits directly, and the ClashMeta Go core
is reached through an NAPI bridge.

## Layout

```
ohos/
├── AppScope/                     App-level config, icon and label
├── build-profile.json5           Project build config (API 26, HarmonyOS 26.0.0)
├── hvigorfile.ts                 Project hvigor script
├── hvigor/hvigor-config.json5    hvigor settings
└── entry/                        HAP module
    ├── build-profile.json5       Module build config + CMake (arm64-v8a)
    ├── hvigorfile.ts             Module hvigor script
    ├── obfuscation-rules.txt     Release obfuscation rules
    └── src/main/
        ├── module.json5          Abilities, VPN extension, permissions
        ├── ets/
        │   ├── entryability/     EntryAbility (UI entry)
        │   ├── vpnability/       FlClashVpnAbility (VpnExtensionAbility)
        │   ├── common/           Constants and enums
        │   ├── model/            Data models
        │   ├── core/             CoreBridge (NAPI) and VpnController
        │   ├── store/            Observable app state
        │   └── pages/Index.ets   Dashboard, proxies, profiles and tools tabs
        ├── cpp/                  NAPI C++ bridge
        │   ├── CMakeLists.txt
        │   ├── napi_init.cpp     Exposes invokeMethod; core seam lives here
        │   └── types/libflclashcore/  .so type declarations
        └── resources/            Strings, colors, icon, page routes
```

## Build

Requires a HarmonyOS SDK (API 26 / HarmonyOS 26.0.0) and its bundled hvigor
toolchain. The entry module enables immersive light via the
`ohos.arkui.UIMaterial.state` metadata and API 26 system materials. With DevEco
Studio, open the `ohos/` directory and build `entry`.
From the command line:

```bash
cd ohos
hvigorw --mode module -p module=entry@default -p product=default assembleHap
```

The output is `entry/build/default/outputs/default/entry-default-unsigned.hap`,
which contains the ArkTS bytecode, the `libflclashcore.so` NAPI library and
`module.json`. Signing: configure `signingConfigs` in `build-profile.json5`
with a profile from AppGallery Connect, or use DevEco Studio's automatic
debug signing for a local device.

## Go core integration

The ClashMeta Go core cannot be consumed through `gomobile bind` on HarmonyOS.
Use `scripts/build_core.ps1` to cross-compile `core/ohos` with a Go toolchain
patched for OpenHarmony TLS descriptors, such as `go1.27.4-hmos`. Stock Go with
`GOOS=linux` produces `initial-exec` TLS relocations that HarmonyOS musl refuses
when the library is `dlopen`ed. The script uses `GOOS=openharmony`, `GOARCH=arm64`,
`-buildmode=c-shared`, tags `ohos,with_gvisor`, and the OHOS clang/sysroot. Rerun
it after every change under `core/ohos/`; otherwise Hvigor packages the stale
`entry/libs/arm64-v8a/libflclash_core.so`. The built library is loaded by
`entry/src/main/cpp/napi_init.cpp`, and `CoreBridge.ets` calls
`native.invokeMethod(method, payload)`.

```powershell
.\ohos\scripts\build_core.ps1 -SdkHome "F:\Program Files\Huawei\DevEco Studio\sdk"
```

The VPN path is already native: `VpnController` starts and stops the
`FlClashVpnAbility` extension through `vpnExtension.startVpnExtensionAbility`
and waits for the API 26 VPN consent dialog. The ability creates the TUN with
`vpnExtension.createVpnConnection`, registers `VpnConnection.protect` as the
core's socket protector, then hands the file descriptor to `FlClashStartTun`.
Imported profiles stay in the app sandbox; they are not saved as system VPN
profiles in Settings.
