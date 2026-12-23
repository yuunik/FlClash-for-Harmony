const SPLASH_LOGO_SIZE: number = 132;
const SPLASH_ENTER_MS: number = 160;
const SPLASH_EXIT_MS: number = 220;

@Component
export struct SplashOverlay {
  @Prop @Watch('handleExitingChange') exiting: boolean = false;
  onFinished?: () => void;

  @State private rootOpacity: number = 1;
  @State private logoOpacity: number = 0;

  private exitTimer: number = -1;
  private hasExitStarted: boolean = false;

  aboutToAppear(): void {
    this.getUIContext().animateTo({
      duration: SPLASH_ENTER_MS,
      curve: Curve.EaseOut,
    }, () => {
      this.logoOpacity = 1;
    });
  }

  aboutToDisappear(): void {
    if (this.exitTimer >= 0) {
      clearTimeout(this.exitTimer);
      this.exitTimer = -1;
    }
  }

  private handleExitingChange(): void {
    if (!this.exiting || this.hasExitStarted) {
      return;
    }
    this.hasExitStarted = true;
    this.getUIContext().animateTo({
      duration: SPLASH_EXIT_MS,
      curve: Curve.EaseOut,
    }, () => {
      this.rootOpacity = 0;
    });
    this.exitTimer = setTimeout((): void => {
      this.exitTimer = -1;
      if (this.onFinished !== undefined) {
        this.onFinished();
      }
    }, SPLASH_EXIT_MS + 10);
  }

  @Builder
  private LogoSection(): void {
    Image($r('app.media.splash_logo'))
      .width(SPLASH_LOGO_SIZE)
      .height(SPLASH_LOGO_SIZE)
      .objectFit(ImageFit.Contain)
      .interpolation(ImageInterpolation.High)
      .opacity(this.logoOpacity)
      .accessibilityLevel('no')
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      this.LogoSection()
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.splash_background'))
    .opacity(this.rootOpacity)
    .hitTestBehavior(HitTestMode.Block)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
