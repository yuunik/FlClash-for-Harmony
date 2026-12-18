const SPLASH_ICON_SIZE: number = 132;
const SPLASH_AURA_SIZE: number = 264;

@Component
export struct SplashOverlay {
  @Prop @Watch('onExitingChange') exiting: boolean = false;
  onFinished?: () => void;

  @State private rootOpacity: number = 1;
  @State private glowOpacity: number = 0.45;
  @State private glowScale: number = 0.92;
  @State private topHaloOpacity: number = 0.48;
  @State private shimmerOffsetX: number = -280;

  private exitTimer: number = -1;
  private exitStarted: boolean = false;

  aboutToAppear(): void {
    this.startAnimations();
  }

  aboutToDisappear(): void {
    if (this.exitTimer >= 0) {
      clearTimeout(this.exitTimer);
      this.exitTimer = -1;
    }
  }

  private startAnimations(): void {
    const uiContext = this.getUIContext();
    uiContext.animateTo({
      duration: 1650,
      curve: Curve.EaseInOut,
      iterations: -1,
      playMode: PlayMode.Alternate,
    }, () => {
      this.glowOpacity = 0.95;
      this.glowScale = 1.1;
      this.topHaloOpacity = 0.85;
    });

    uiContext.animateTo({
      duration: 1500,
      delay: 100,
      curve: Curve.EaseInOut,
      iterations: -1,
      playMode: PlayMode.Normal,
    }, () => {
      this.shimmerOffsetX = 280;
    });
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
      Column()
        .width('100%')
        .height('100%')
        .radialGradient({
          center: ['25%', '20%'],
          radius: '65%',
          colors: [
            ['#30467BFF', 0.0],
            ['#1A2E5ECC', 0.50],
            ['#00000000', 1.0],
          ],
        })
        .opacity(this.topHaloOpacity)
        .hitTestBehavior(HitTestMode.None)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])

      Stack({ alignContent: Alignment.Center }) {
        Column()
          .width(SPLASH_AURA_SIZE)
          .height(SPLASH_AURA_SIZE)
          .radialGradient({
            center: ['50%', '54%'],
            radius: '50%',
            colors: [
              ['#3A52A0F5', 0.0],
              ['#2550A8E6', 0.44],
              ['#004A83F5', 1.0],
            ],
          })
          .opacity(this.glowOpacity)
          .scale({ x: this.glowScale, y: this.glowScale })
          .hitTestBehavior(HitTestMode.None)

        Image($r('app.media.splash_icon'))
          .width(SPLASH_ICON_SIZE)
          .height(SPLASH_ICON_SIZE)
          .objectFit(ImageFit.Contain)
          .interpolation(ImageInterpolation.High)

        Stack() {
          Column()
            .width(136)
            .height(260)
            .linearGradient({
              angle: 118,
              colors: [
                ['#00FFFFFF', 0.0],
                ['#00FFFFFF', 0.24],
                ['#34DCEBFF', 0.42],
                ['#7AFFFFFF', 0.50],
                ['#34A8CCFF', 0.58],
                ['#00FFFFFF', 0.76],
                ['#00FFFFFF', 1.0],
              ],
            })
            .translate({ x: this.shimmerOffsetX })
        }
        .width(SPLASH_AURA_SIZE)
        .height(SPLASH_AURA_SIZE)
        .borderRadius(SPLASH_AURA_SIZE / 2)
        .clip(true)
        .hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%')
    .height('100%')
    .clip(true)
    .linearGradient({
      angle: 135,
      colors: [
        [$r('app.color.splash_background_start'), 0.0],
        [$r('app.color.splash_background_middle'), 0.52],
        [$r('app.color.splash_background_end'), 1.0],
      ],
    })
    .opacity(this.rootOpacity)
    .hitTestBehavior(HitTestMode.Block)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
