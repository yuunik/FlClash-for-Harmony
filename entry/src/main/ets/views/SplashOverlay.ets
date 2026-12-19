const SPLASH_LOGO_HEIGHT: number = 340;

/**
 * 开屏启动页。
 *
 * 整屏背景取自应用图标自身的底材（浅色珍珠白极光 / 深色深靛极光），
 * 中央只放图标里的标识（两条胶囊、圆环、蓝色横杠），不再出现图标方框。
 * 进入时背景淡入、标识轻微放大浮现；退出时整层淡出。
 */
@Component
export struct SplashOverlay {
  @Prop @Watch('onExitingChange') exiting: boolean = false;
  onFinished?: () => void;

  @State private rootOpacity: number = 1;
  @State private bgOpacity: number = 0;
  @State private logoOpacity: number = 0;
  @State private logoScale: number = 0.94;

  private exitTimer: number = -1;
  private exitStarted: boolean = false;

  aboutToAppear(): void {
    this.getUIContext().animateTo({
      duration: 300,
      curve: Curve.EaseOut,
    }, () => {
      this.bgOpacity = 1;
    });
    this.getUIContext().animateTo({
      duration: 460,
      curve: Curve.EaseOut,
    }, () => {
      this.logoOpacity = 1;
      this.logoScale = 1;
    });
  }

  aboutToDisappear(): void {
    if (this.exitTimer >= 0) {
      clearTimeout(this.exitTimer);
      this.exitTimer = -1;
    }
  }

  private onExitingChange(): void {
    if (!this.exiting || this.exitStarted) {
      return;
    }
    this.exitStarted = true;
    this.getUIContext().animateTo({
      duration: 280,
      curve: Curve.EaseOut,
    }, () => {
      this.rootOpacity = 0;
    });
    this.exitTimer = setTimeout((): void => {
      this.exitTimer = -1;
      if (this.onFinished !== undefined) {
        this.onFinished();
      }
    }, 290);
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Image($r('app.media.splash_bg'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .opacity(this.bgOpacity)

      Image($r('app.media.splash_logo'))
        .height(SPLASH_LOGO_HEIGHT)
        .objectFit(ImageFit.Contain)
        .opacity(this.logoOpacity)
        .scale({ x: this.logoScale, y: this.logoScale })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.splash_background'))
    .opacity(this.rootOpacity)
    .hitTestBehavior(HitTestMode.Block)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
