# HarmonyOS Native Development Status

Last updated: 2026-12-16

## Current milestone

Native HarmonyOS NEXT client on SDK API 26, using ArkTS/ArkUI, the Stage model,
`VpnExtensionAbility`, and the NAPI bridge to the ClashMeta Go core.

## Completed

- Created the native `ohos/` HAP project with `EntryAbility`, resources, icon,
  CMake, and the `FlClashVpnAbility` VPN extension.
- Upgraded `compatibleSdkVersion` and `targetSdkVersion` to `26.0.0`.
- Enabled API 26 immersive system materials and added the dashboard, proxies,
  profiles, and tools tabs.
- Removed the homepage back button and disabled tab-bar touch feedback.
- Added profile import from URL, local file, and pasted YAML, plus profile
  selection, update, delete, and saved proxy selections.
- Added VPN start/stop, API 26 authorization observation, TUN creation, and the
  Go core socket-protector bridge.
- Replaced cross-process Preferences status sharing with a bundle-restricted
  common event, so the UI can observe `VpnExtensionAbility` state changes.
- Added Apple, GitHub, and Google connectivity cards; Google checks
  `www.google.com` and failures show a toast.
- Added `scripts/build_core.ps1` for reproducible OpenHarmony arm64 core builds.
- Removed machine-local signing paths and passwords from `build-profile.json5`.
- Added generated core libraries and HAP/build outputs to `.gitignore`.

## Current verification status

- A fresh `assembleHap` succeeded on 2026-12-16 with ArkTS, CMake and HAP
  packaging. It produces an unsigned HAP only.
- The core library is rebuilt with the `go1.27.4-hmos` toolchain and exports
  `FlClashSetProtectCallback` and `FlClashGetLastError`. Its TLS relocations are
  `R_AARCH64_TLSDESC`, which HarmonyOS musl accepts on `dlopen`. Stock Go with
  `GOOS=linux` produced `initial-exec` relocations and failed on launch.
- Core libraries stay ignored and must be regenerated with
  `scripts/build_core.ps1` after every change under `core/ohos/`.
- Signing is intentionally not stored in Git. Configure DevEco automatic debug
  signing or a local release profile before installing a signed HAP.

## Todo

- [x] Classify failures into `配置问题` and `软件出错` across import, VPN start
  and connectivity checks, with the Go core supplying error kinds.
- [x] Build the HAP with the current ArkTS/NAPI sources.
- [x] Rebuild `libflclash_core.so` with the OpenHarmony TLS-patched Go and
  verify its symbols and `R_AARCH64_TLSDESC` relocations.
- [ ] Install a signed HAP on a HarmonyOS device.
- [ ] Verify VPN authorization, `STARTING -> RUNNING`, stop, and failure states.
- [ ] Verify Google/GitHub/Apple connectivity tests traverse the VPN.
- [ ] If Google still fails, use `出口诊断` and read the reported failure kind:
  `配置问题` points at the subscription, node or rules; `软件出错` points at
  the core/VPN bridge.
- [ ] Run the final repository checks required by the touched platforms.

## Build commands

From the repository root:

```powershell
.\ohos\scripts\build_core.ps1 -SdkHome "F:\Program Files\Huawei\DevEco Studio\sdk"
```

If Go is not on `PATH`, pass `-GoBin "C:\path\to\go.exe"`.

Then build the HAP:

```powershell
cd ohos
& 'F:\Program Files\Huawei\DevEco Studio\tools\node\node.exe' 'F:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js' --mode module -p module=entry@default -p product=default -p requiredDeviceType=phone assembleHap --analyze=normal --parallel --incremental --daemon
```
