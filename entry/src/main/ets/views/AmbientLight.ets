import { FlTheme, ThemePalette } from '../common/FlTheme';

/**
 * 沉浸光感环境光场。
 *
 * 在页面最底层铺三处柔和的径向光斑，作为系统材质（ImmersiveMaterial）的折射光源：
 * 材质卡片的模糊层会把这里的光晕扩散成通透的"光感"，关闭液态玻璃或设备不支持时
 * 整个光场不渲染，回退到纯色页面背景。
 *
 * 该组件只做背景装饰，命中测试被关闭，不影响任何交互。
 */
@Component
export struct AmbientLight {
  @Prop palette: ThemePalette = FlTheme.palette(false);
  @Prop active: boolean = true;
  /** 光场强度：1 为默认，可在弹层/子页里调低避免过度。 */
  @Prop opacityScale: number = 1;
  /** 光场缓慢漂移相位（0 → 1），仅为材质提供流动的折射光源。 */
  @State private drift: number = 0;

  aboutToAppear(): void {
    if (!this.active) {
      return;
    }
    // 12s 往返漂移：整层做一次缓动缩放/位移，开销只在合成阶段
    this.getUIContext().animateTo({
      duration: 12000,
      curve: Curve.EaseInOut,
      iterations: -1,
      playMode: PlayMode.Alternate,
    }, () => {
      this.drift = 1;
    });
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.active) {
        // 主光源：品牌色光晕自左上角漫射
        Column()
          .width(560)
          .height(560)
          .position({ x: '-28%', y: '-32%' })
          .radialGradient({
            center: ['50%', '50%'],
            radius: 280,
            colors: [
              [FlTheme.tint(this.palette.primary, this.palette.isDark ? '3D' : '2E'), 0.0],
              [FlTheme.tint(this.palette.primary, '00'), 1.0],
            ],
          })

        // 辅光源：次要色，右上方向，丰富色相层次
        Column()
          .width(480)
          .height(480)
          .position({ x: '42%', y: '0%' })
          .radialGradient({
            center: ['50%', '50%'],
            radius: 240,
            colors: [
              [FlTheme.tint(this.palette.series2, this.palette.isDark ? '33' : '26'), 0.0],
              [FlTheme.tint(this.palette.series2, '00'), 1.0],
            ],
          })

        // 底光：让底部导航栏的材质有可折射的层次
        Column()
          .width(620)
          .height(620)
          .position({ x: '-18%', y: '54%' })
          .radialGradient({
            center: ['50%', '50%'],
            radius: 310,
            colors: [
              [FlTheme.tint(this.palette.primary, this.palette.isDark ? '2E' : '1F'), 0.0],
              [FlTheme.tint(this.palette.primary, '00'), 1.0],
            ],
          })
      }
    }
    .width('100%')
    .height('100%')
    .clip(true)
    .scale({ x: 1 + 0.05 * this.drift, y: 1 + 0.05 * this.drift })
    .translate({ x: -12 * this.drift, y: 9 * this.drift })
    .opacity(this.active ? this.opacityScale : 0)
    .hitTestBehavior(HitTestMode.None)
  }
}
