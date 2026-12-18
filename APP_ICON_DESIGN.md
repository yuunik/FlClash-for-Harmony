# FlClash 鸿蒙版应用图标设计文档

本文档面向项目开发者，记录了 FlClash 鸿蒙版（`ohos/`）的应用图标设计方案、当前工程资源结构，以及后续让 AI Agent 协助更换或微调图标时可直接使用的提示词模板。

> AI Agent 参考规范与索引位于 [`.agents/hmos-app-icon-designs.md`](../.agents/hmos-app-icon-designs.md)。

---

## 一、三套设计方案

基于项目原图标（[`assets/images/icon.png`](../assets/images/icon.png)：紫蓝双斜胶囊 + 底部天蓝圆点）与鸿蒙（HMOS）系统图标视觉基因（超椭圆容器、空间光感、标志性蓝色横杠）设计：

| 方案 | 视觉风格 | 融合方式 | 预览图 |
| :--- | :--- | :--- | :--- |
| **方案 A：深邃暗色经典版** | 纯黑曜石超椭圆 + 微立体高光 | 完整保留 FlClash 三段配色与几何，在底部天蓝圆点正下方加入带柔光的鸿蒙蓝横杠 | [concept-a-dark.jpg](../.agents/assets/hmos-app-icon/concept-a-dark.jpg) |
| **方案 B：浅色鸿蒙光感版（当前正式启用）** | 珠光浅白至冰灰渐变 + HarmonyOS NEXT 空间玻璃质感 | 延续浅色桌面版 FlClash 的洁净感，叠加微立体材质与底部鸿蒙蓝横杠 | [concept-b-light.jpg](../.agents/assets/hmos-app-icon/concept-b-light.jpg) |
| **方案 C：HMOS「O + 蓝杠」融合版** | 纯黑底板 + 高对比扁平矢量 | 将 FlClash 底部圆点演绎为 HMOS 标志性的白色圆环「O」配蓝色横杠 | [concept-c-fusion.jpg](../.agents/assets/hmos-app-icon/concept-c-fusion.jpg) |

---

## 二、当前工程资源清单（方案 B）

| 用途 | 文件路径 | 规格要求 |
| :--- | :--- | :--- |
| 桌面启动图标（AppScope） | [`ohos/AppScope/resources/base/media/app_icon.png`](AppScope/resources/base/media/app_icon.png) | `1024×1024` 满画布 PNG（无预裁圆角、无外白边，由鸿蒙系统自动超椭圆裁切） |
| 桌面启动图标（Entry） | [`ohos/entry/src/main/resources/base/media/app_icon.png`](entry/src/main/resources/base/media/app_icon.png) | 与 AppScope 保持完全一致的 `1024×1024` 满画布 PNG |
| 启动页中心前景图标 | [`ohos/entry/src/main/resources/base/media/splash_icon.png`](entry/src/main/resources/base/media/splash_icon.png) | `512×512` 透明底 PNG（仅含图形主体与柔和空间投影） |
| 启动页光感动画层 | [`ohos/entry/src/main/ets/views/SplashOverlay.ets`](entry/src/main/ets/views/SplashOverlay.ets) | 以 `132vp × 132vp` 居中展示 `splash_icon.png`，叠加鸿蒙空间微光与斜向流光 |
| 系统启动窗底色与占位 | [`ohos/entry/src/main/resources/base/element/color.json`](entry/src/main/resources/base/element/color.json)、[`ohos/entry/src/main/module.json5`](entry/src/main/module.json5) | `start_window_background` 与启动页背景一致（`#FFF5F8FD`），`startWindowIcon` 使用 `transparent_window` 避免系统 `256vp` 大图收缩跳变 |

---

## 三、让 Agent 更换图标的提示词模板

后续需要更换或调整鸿蒙应用图标时，可直接复制以下对应提示词发给 Agent：

### 1. 切换为文档中已有的其他方案（例如切换为方案 A 或方案 C）

```text
请参考 @.agents/hmos-app-icon-designs.md，将 FlClash 鸿蒙版（ohos/）的应用图标和启动页切换为【方案 A（深邃暗色经典版） / 方案 C（HMOS「O + 蓝杠」融合版）】：
1. 基于对应预览图生成 1024×1024 满画布（无外白边、无预裁圆角）的 PNG，替换 ohos/AppScope/resources/base/media/app_icon.png 和 ohos/entry/src/main/resources/base/media/app_icon.png；
2. 同步提取透明背景的 512×512 前景图替换 ohos/entry/src/main/resources/base/media/splash_icon.png；
3. 同步更新 ohos/entry/src/main/resources/base/element/color.json 中的 start_window_background 和 ohos/entry/src/main/ets/views/SplashOverlay.ets 中的背景渐变与微光配色，使其与新图标的暗色/浅色风格无缝衔接。
```

### 2. 使用你新上传的图标替换

```text
请参考 @.agents/hmos-app-icon-designs.md 中的鸿蒙图标规范，将我上传的这张新图标应用到 FlClash 鸿蒙版（ohos/）：
1. 确保生成 1024×1024 满画布（无外白边、无圆角边框、主体处于安全区内）的 PNG，同时替换 ohos/AppScope/resources/base/media/app_icon.png 和 ohos/entry/src/main/resources/base/media/app_icon.png；
2. 提取透明底 512×512 前景图形写入 ohos/entry/src/main/resources/base/media/splash_icon.png；
3. 保持启动页图标为 132vp 固定尺寸无缩放跳变，并将 ohos/entry/src/main/resources/base/element/color.json 与 ohos/entry/src/main/ets/views/SplashOverlay.ets 的背景及微光调整为与新图标一致的色调。
```

### 3. 仅微调当前启动页图标大小或微光效果

```text
请修改 ohos/entry/src/main/ets/views/SplashOverlay.ets，保持当前鸿蒙图标不变，将启动页中心图标尺寸调整为【例如：112vp / 148vp】，【或描述你期望的微光颜色、亮度、动画时长】，并确保加载完成后再平滑切换至首页。
```
