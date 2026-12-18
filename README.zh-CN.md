# FlClash-for-Harmony（原生版）

> 语言：[English](README.md) | **简体中文** | [日本語](README.ja.md) | [한국어](README.ko.md)

| 深色模式图标 | 浅色模式图标 |
| :---: | :---: |
| <img src="AppScope/resources/base/media/app_icon.png" width="160" alt="FlClash-for-Harmony 深色图标"> | <img src="AppScope/resources/base/media/app_icon_light.png" width="160" alt="FlClash-for-Harmony 浅色图标"> |

FlClash-for-Harmony 是 HarmonyOS NEXT 原生客户端。它不是跨端套壳：界面、Ability 与 VPN 服务直接使用 HarmonyOS Kit 编写，ClashMeta Go 核心通过 NAPI 桥接调用。

- 平台：HarmonyOS NEXT，SDK API 26 / HarmonyOS 26.0.0。
- 技术栈：ArkTS + ArkUI + Stage 模型 + `VpnExtensionAbility` + CMake/NAPI。
- 许可：GPL-3.0（见 `oh-package.json5`）。

## 功能特性

- **原生 VPN 隧道**：通过 `VpnExtensionAbility` 创建 TUN，把 socket protector 回调交给 Go 核心，支持 API 26 授权流程与运行态观察。
- **配置管理**：导入 URL 订阅、本地文件、YAML 文本或剪贴板内容；切换、更新、删除配置；保存各策略组的节点选择。
- **代理控制**：策略组标签页/分组列表、节点延迟测试、按延迟或名称排序、隐藏超时节点、卡片尺寸切换。
- **仪表盘**：实时流量、运行时间、出口信息、出站模式、服务连通性检测、配置切换、内存详情，以及可编辑的卡片布局。
- **工具箱**：请求追踪、GEOIP/GEOSITE 资源、日志、主题、分应用访问控制、备份还原、高级网络配置、常规设置、开发者诊断与关于页面。
- **深浅色适配**：应用内配色、系统启动窗、开屏动画与桌面图标均随颜色模式切换；深色保持黑底图标，浅色改为白底图标。
- **本地数据**：配置、规则数据与节点选择保存在应用沙箱内，不写入系统 VPN 配置列表。

## 应用图标与开屏

图标与开屏随颜色模式切换：深色模式沿用现有黑底图标与深色渐变开屏；浅色模式仅把中性底色反相为白底，紫蓝图形保持不变，白环改为黑环以保证可见性。

| 用途 | 深色资源 | 浅色资源 |
| :--- | :--- | :--- |
| 桌面默认图标 | `AppScope/resources/base/media/app_icon.png` | `AppScope/resources/base/media/app_icon_light.png`（备用图标） |
| Entry 图标 | `entry/src/main/resources/dark/media/app_icon.png` | `entry/src/main/resources/base/media/app_icon.png` |
| 开屏前景 | `entry/src/main/resources/dark/media/splash_icon.png` | `entry/src/main/resources/base/media/splash_icon.png` |
| 启动窗底色 | `entry/src/main/resources/dark/element/color.json` | `entry/src/main/resources/base/element/color.json` |

桌面图标通过 `bundleManager.setAlternateIcon` 在 API 26 上切换：深色取消备用图标回到默认黑底图标，浅色启用 `light` 备用图标。开屏渐变由 `$r('app.color.splash_background_*')` 驱动，资源限定符自动选择明暗配色。

## 目录结构

```text
ohos/
├── AppScope/                        应用级配置、图标、名称
│   ├── app.json5                    包名、版本、默认图标与 alternateIcons
│   └── resources/                   应用级 base/dark 资源
├── build-profile.json5              项目构建配置（API 26 / HarmonyOS 26.0.0）
├── hvigorfile.ts                    项目 hvigor 脚本
├── hvigor/hvigor-config.json5       hvigor 设置
├── oh-package.json5                 包信息、版本与许可
├── scripts/build_core.ps1           交叉编译 OpenHarmony arm64 Go 核心
└── entry/                           主 HAP 模块
    ├── build-profile.json5          模块构建配置
    ├── hvigorfile.ts                模块 hvigor 脚本
    ├── obfuscation-rules.txt        发布混淆规则
    └── src/main/
        ├── module.json5             Ability、VPN 扩展与权限声明
        ├── cpp/                     NAPI C++ 桥接与类型声明
        │   ├── CMakeLists.txt
        │   ├── napi_init.cpp        暴露 invokeMethod
        │   └── types/libflclashcore/
        ├── ets/
        │   ├── entryability/        EntryAbility（UI 入口）
        │   ├── vpnability/          FlClashVpnAbility（VPN 扩展）
        │   ├── common/              常量、主题、字形与事件
        │   ├── model/               数据模型
        │   ├── core/                CoreBridge、ProfileManager、VpnController
        │   ├── store/               可观察应用状态
        │   ├── views/               各页面与组件
        │   └── pages/Index.ets      底部导航与页面装配
        └── resources/               字符串、颜色、图标、页面路由与数据文件
```

## 快速开始

### 环境要求

- DevEco Studio，安装 HarmonyOS SDK API 26（HarmonyOS 26.0.0）。
- 可用的 hvigor 命令行工具（DevEco Studio 自带）。
- 重建 Go 核心时，还需要：
  - 完整 FlClash 工作区中的 `core/Clash.Meta` 子模块（FlClash fork）；
  - 支持 `openharmony/arm64` 的 HarmonyOS Go fork。官方 Go 会产生 `initial-exec` TLS 重定位，HarmonyOS 的 musl 在 `dlopen` 时拒绝加载。

### 准备 Go 核心

本仓库已提交预编译的 `entry/libs/arm64-v8a/libflclash_core.so`，常规构建可直接使用。若需从源码重建，请将本仓库作为完整 FlClash 工作区的 `ohos/` 目录，然后从工作区根目录运行：

```powershell
./ohos/scripts/build_core.ps1 -SdkHome "$env:DEVECO_SDK_HOME"
```

Go 不在 `PATH` 时可用 `-GoBin` 指向 HarmonyOS Go fork。脚本会检查 `openharmony/arm64` 目标、调用 OHOS clang/sysroot，并用 `llvm-readelf` 拒绝 `initial-exec` TLS 重定位。产物会覆盖 `entry/libs/arm64-v8a/libflclash_core.so`，重建后请一并提交更新后的库文件。

### 构建 HAP

在 `ohos/` 目录执行：

```bash
hvigorw --mode module -p module=entry@default -p product=default -p requiredDeviceType=phone assembleHap
```

若 `hvigorw` 不在 `PATH`，可调用 DevEco Studio 自带的脚本：

```bash
node <DevEco Studio>/tools/hvigor/bin/hvigorw.js \
  --mode module -p module=entry@default -p product=default \
  -p requiredDeviceType=phone assembleHap
```

某些受管环境会拦截 hvigor 守护进程；此时可追加 `--no-daemon`。

产物为 `entry/build/default/outputs/default/entry-default-unsigned.hap`。签名可使用 DevEco Studio 自动调试签名，或在 `build-profile.json5` 中配置 AppGallery Connect 的签名材料；签名配置不保存在 Git 中。

## 操作指南

### 1. 启动与 VPN

1. 启动后先看到开屏动画，随后进入仪表盘。
2. 点击仪表盘中的启动按钮，系统弹出 API 26 VPN 授权对话框，确认后状态从 `STARTING` 变为 `RUNNING`。
3. 停止时再次点击该按钮。核心异常时仪表盘会显示错误分类：配置问题或软件出错。
4. 顶部状态区可查看出口探测结果、运行时间、运营商/ASN；开发者模式下可进行出口诊断与 GC。

### 2. 配置

1. 切换到“配置”页，点击右上角 `+` 添加配置。
2. 选择 URL、文本或文件方式导入；也可从剪贴板智能识别订阅链接或 YAML。
3. 在配置卡片上点“更多”可：设为当前、编辑 YAML、更新远程订阅、复制订阅链接、删除配置。
4. 卡片上的同步按钮可单独更新订阅；顶部同步按钮更新全部订阅，排序按钮可调整配置顺序。

### 3. 代理

1. 切换到“代理”页，顶部标签可切换策略组；设置按钮可切换标签页/分组列表、排序方式、卡片尺寸，并开启“隐藏超时节点”。
2. 点击节点卡片可切换当前节点；点击延迟标签可单独测试该节点。
3. 下拉列表或点击闪电按钮可测试分组延迟；定位按钮滚动到当前选中的节点。
4. 未测速的延迟显示为闪电图标，超时显示“超时”；测速结果不会被后台快照覆盖。

### 4. 仪表盘

1. 点击右上角编辑按钮进入编辑模式，可隐藏或恢复卡片，完成后点“完成编辑”。
2. 可查看实时网速、出站模式、当前配置、代理组概要、内网 IP 与核心内存。
3. 服务连通性卡片可一次性检测多个常用服务；配置卡片可快速切换配置；内存卡片可查看详细占用。

### 5. 工具

- **请求**：实时连接追踪、命中规则与连接管理。
- **资源**：GEOIP / GEOSITE 数据库与外部规则集。
- **日志**：核心日志实时查看与级别过滤。
- **设置**：主题（跟随系统/浅色/深色、纯黑、主题色、液态玻璃）、分应用访问控制、备份还原、高级网络配置、常规设置、免责声明、开发者模式与关于页面。

### 6. 主题与图标

1. 进入“工具 → 主题”选择跟随系统、浅色或深色。
2. 切换颜色模式会同步应用内配色、启动窗、开屏渐变与桌面图标。
3. 深色使用黑底图标；浅色使用白底图标，图形主体保持不变。

## 代码引用来源

- **Go 核心**：ClashMeta / mihomo 的 FlClash fork，源码位于完整工作区的 `core/Clash.Meta`，本仓库通过 `entry/src/main/cpp/napi_init.cpp` 与 `entry/src/main/ets/core/CoreBridge.ets` 调用。上游项目：<https://github.com/MetaCubeX/mihomo>、<https://github.com/chen08209/Clash.Meta>。
- **主项目**：FlClash 桌面与 Android 客户端，提供产品定义、图标基型与跨平台设计约定：<https://github.com/chen08209/FlClash>。
- **图标设计**：基于 FlClash 几何标识（紫蓝双斜胶囊 + 天蓝圆点）融合 HarmonyOS 超椭圆容器、空间光感与蓝色横杠；设计记录见 `APP_ICON_DESIGN.md` 与 `DEVELOPMENT.md`。
- **系统能力**：HarmonyOS SDK / ArkUI / ArkTS、Ability Kit、Network Kit、ArkTS Kit、Performance Analysis Kit、Core File Kit，以及 API 26 沉浸式材质与 `setAlternateIcon`。
- **数据文件**：`entry/src/main/resources/rawfile/` 中的 `GEOIP.metadb`、`GEOSITE.dat` 与 `cacert.pem` 来自 mihomo/Clash 生态的规则数据与 CA 证书集合。

## 鸣谢

- 感谢 [mihomo](https://github.com/MetaCubeX/mihomo) 与 ClashMeta 社区提供稳定、可扩展的代理核心。
- 感谢 [FlClash](https://github.com/chen08209/FlClash) 主项目及其贡献者，本移植沿用其产品设计与核心构建约定。
- 感谢华为 HarmonyOS / OpenHarmony 开发者文档与社区，为 ArkUI 沉浸式材质、VPN 扩展与深浅色资源适配提供参考。
- 感谢所有在真机上安装、反馈与协助验证 VPN 授权、TUN 建连和深浅色切换的用户。

## 许可

本项目采用 GPL-3.0 许可证分发，详见 `oh-package.json5`。上游核心与数据文件各自遵循其原始许可。
