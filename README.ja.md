# FlClash-for-Harmony

> 言語: [English](README.md) | [简体中文](README.zh-CN.md) | **日本語** | [한국어](README.ko.md)

| ダークモードのアイコン | ライトモードのアイコン |
| :---: | :---: |
| <img src="AppScope/resources/base/media/app_icon.png" width="160" alt="FlClash-for-Harmony ダークアイコン"> | <img src="AppScope/resources/base/media/app_icon_light.png" width="160" alt="FlClash-for-Harmony ライトアイコン"> |

FlClash-for-Harmony は FlClash のネイティブ HarmonyOS NEXT クライアントです。クロスプラットフォームのシェルではなく、UI、Ability、VPN サービスは HarmonyOS Kit に対して直接記述され、ClashMeta Go コアには NAPI ブリッジ経由でアクセスします。

- プラットフォーム: HarmonyOS NEXT、SDK API 26 / HarmonyOS 26.0.0。
- スタック: ArkTS + ArkUI + Stage モデル + `VpnExtensionAbility` + CMake/NAPI。
- ライセンス: GPL-3.0 (`oh-package.json5` を参照)。

## 機能

- **ネイティブ VPN トンネル**: `VpnExtensionAbility` を通じて TUN を作成し、ソケット保護コールバックを Go コアに渡します。API 26 の認可フローと実行時の状態監視に対応します。
- **プロファイル管理**: URL の購読、ローカルファイル、YAML テキスト、クリップボードの内容をインポートできます。プロファイルの切り替え、更新、削除、グループごとのノード選択の記憶に対応します。
- **プロキシ制御**: ポリシーグループのタブまたはグループ化リスト、ノードの遅延テスト、遅延順・名前順の並べ替え、タイムアウトしたノードの非表示、カードサイズの切り替えに対応します。
- **ダッシュボード**: リアルタイムトラフィック、稼働時間、エグレス情報、アウトバウンドモード、サービス接続チェック、プロファイル切り替え、メモリ詳細、編集可能なカードレイアウトを提供します。
- **ツールボックス**: リクエストトレース、GEOIP/GEOSITE リソース、ログ、テーマ、アプリごとのアクセス制御、バックアップと復元、高度なネットワーク設定、一般設定、開発者向け診断、バージョン情報ページ。
- **ダークテーマとライトテーマ**: アプリ内の色、システムのスタートウィンドウ、スプラッシュアニメーション、ランチャーアイコンがカラーモードに連動します。ダークモードでは黒いアイコンを維持し、ライトモードでは白背景のアイコンを使用します。
- **ローカルデータ**: プロファイル、ルールデータ、ノード選択はアプリサンドボックスに保存され、システムの VPN プロファイル一覧には書き込まれません。

## アイコンとスプラッシュ画面

アイコンとスプラッシュ画面はカラーモードに連動します。ダークモードでは既存の黒いアイコンとダーク色のグラデーションスプラッシュを維持します。ライトモードではニュートラルな背景のみを白に反転し、紫青色のアートワークは維持したまま、白いリングを視認性のために黒に変更します。

| 用途 | ダーク用リソース | ライト用リソース |
| :--- | :--- | :--- |
| 既定のランチャーアイコン | `AppScope/resources/base/media/app_icon.png` | `AppScope/resources/base/media/app_icon_light.png` (代替アイコン) |
| エントリアイコン | `entry/src/main/resources/dark/media/app_icon.png` | `entry/src/main/resources/base/media/app_icon.png` |
| スプラッシュの前景 | `entry/src/main/resources/dark/media/splash_icon.png` | `entry/src/main/resources/base/media/splash_icon.png` |
| スタートウィンドウの背景 | `entry/src/main/resources/dark/element/color.json` | `entry/src/main/resources/base/element/color.json` |

ランチャーアイコンは API 26 で `bundleManager.setAlternateIcon` により切り替わります。ダークモードでは代替アイコンを解除して既定の黒いアイコンに戻し、ライトモードでは `light` の代替アイコンを有効にします。スプラッシュのグラデーションは `$r('app.color.splash_background_*')` によって制御され、リソース修飾子でライトまたはダークのパレットが選択されます。

## ディレクトリ構造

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

## クイックスタート

### 要件

- HarmonyOS SDK API 26 (HarmonyOS 26.0.0) を備えた DevEco Studio。
- 動作する hvigor コマンドラインツール (DevEco Studio に同梱)。
- Go コアを再ビルドする場合は、さらに以下が必要です:
  - 完全な FlClash ワークスペース内の `core/Clash.Meta` サブモジュール (FlClash フォーク)。
  - `openharmony/arm64` に対応した HarmonyOS 用 Go フォーク。標準の Go が生成する `initial-exec` TLS 再配置は、ライブラリが `dlopen` される際に HarmonyOS の musl が受け付けません。

### Go コアの準備

このリポジトリにはビルド済みの `entry/libs/arm64-v8a/libflclash_core.so` がすでに含まれているため、通常のビルドではそのまま使用できます。ソースから再ビルドする場合は、このリポジトリを完全な FlClash ワークスペースの `ohos/` ディレクトリとして配置し、ワークスペースのルートから次のコマンドを実行します。

```powershell
./ohos/scripts/build_core.ps1 -SdkHome "$env:DEVECO_SDK_HOME"
```

Go が `PATH` にない場合は、`-GoBin` で HarmonyOS 用 Go フォークを指定してください。スクリプトは `openharmony/arm64` ターゲットを確認し、OHOS の clang/sysroot を呼び出し、`llvm-readelf` を用いて `initial-exec` TLS 再配置を拒否します。出力は `entry/libs/arm64-v8a/libflclash_core.so` を上書きします。再ビルド後は更新したライブラリをコミットしてください。

### HAP のビルド

`ohos/` から実行します:

```bash
hvigorw --mode module -p module=entry@default -p product=default -p requiredDeviceType=phone assembleHap
```

`hvigorw` が `PATH` にない場合は、DevEco Studio に同梱のスクリプトを呼び出します:

```bash
node <DevEco Studio>/tools/hvigor/bin/hvigorw.js \
  --mode module -p module=entry@default -p product=default \
  -p requiredDeviceType=phone assembleHap
```

管理環境によっては hvigor デーモンがブロックされることがあります。その場合は `--no-daemon` を追加してください。

出力は `entry/build/default/outputs/default/entry-default-unsigned.hap` です。DevEco Studio の自動デバッグ署名で署名するか、`build-profile.json5` に AppGallery Connect の署名材料を設定してください。署名設定は Git には保存されません。

## 操作ガイド

### 1. 起動と VPN

1. まずスプラッシュアニメーションが表示され、続いてダッシュボードが開きます。
2. ダッシュボードの開始ボタンをタップします。API 26 の VPN 同意ダイアログが表示され、確認後、状態が `STARTING` から `RUNNING` に変わります。
3. もう一度ボタンをタップすると停止します。コアが失敗した場合、ダッシュボードにはプロファイルの問題またはソフトウェアエラーのエラー区分が表示されます。
4. 上部のステータス領域には、エグレス確認の結果、稼働時間、キャリア/ASN が表示されます。開発者モードではエグレス診断と GC が追加されます。

### 2. プロファイル

1. プロファイルタブを開き、右上の `+` をタップしてプロファイルを追加します。
2. URL、テキスト、ファイルでインポートできます。クリップボードの内容も購読リンクまたは YAML として認識されます。
3. プロファイルカードの「その他」を使うと、現在のプロファイルに設定、YAML の編集、リモート購読の更新、購読リンクのコピー、削除ができます。
4. カードの同期ボタンは単一の購読を更新し、上部の同期ボタンはすべての購読を更新します。並べ替えボタンはプロファイルの順序を変更します。

### 3. プロキシ

1. プロキシタブを開きます。上部のタブでポリシーグループを切り替えます。設定ボタンでタブ表示とグループ化リスト表示の切り替え、並べ替えとカードサイズの変更、「タイムアウトしたノードを非表示」の有効化ができます。
2. ノードカードをタップして選択します。遅延表示をタップすると、そのノードのみをテストします。
3. リストを下に引っ張るか、稲妻ボタンをタップするとグループ全体をテストします。位置ボタンは現在選択中のノードまでスクロールします。
4. 未テストの遅延は稲妻アイコンで表示され、タイムアウトは「タイムアウト」と表示されます。テスト済みの結果はバックグラウンドのスナップショットでは上書きされません。

### 4. ダッシュボード

1. 右上の編集ボタンをタップして編集モードに入り、カードを非表示または復元し、完了したら「完了」をタップします。
2. リアルタイム速度、アウトバウンドモード、現在のプロファイル、プロキシグループの概要、イントラネット IP、コアメモリを表示します。
3. サービス接続チェックカードは複数の一般的なサービスを同時に確認します。プロファイルカードはプロファイルを素早く切り替えます。メモリカードは詳細な使用状況を示します。

### 5. ツール

- **リクエスト**: リアルタイムの接続トレース、一致したルール、接続管理。
- **リソース**: GEOIP / GEOSITE データベースと外部ルールセット。
- **ログ**: レベル絞り込み付きのリアルタイムコアログ。
- **設定**: テーマ (システムに従う/ライト/ダーク、完全ブラック、アクセントカラー、リキッドガラス)、アプリごとのアクセス制御、バックアップと復元、高度なネットワーク設定、一般設定、免責事項、開発者モード、バージョン情報ページ。

### 6. テーマとアイコン

1. ツール → テーマを開き、「システムに従う」「ライト」「ダーク」から選択します。
2. カラーモードを変更すると、アプリ内の色、スタートウィンドウ、スプラッシュのグラデーション、ランチャーアイコンが同期します。
3. ダークモードでは黒いアイコン、ライトモードでは白背景のアイコンを使用します。アートワーク自体は同じです。

## コードとソースの参照

- **Go コア**: 完全なワークスペースの `core/Clash.Meta` にある ClashMeta / mihomo の FlClash フォークです。このリポジトリからは `entry/src/main/cpp/napi_init.cpp` と `entry/src/main/ets/core/CoreBridge.ets` を通じて呼び出します。上流プロジェクト: <https://github.com/MetaCubeX/mihomo>, <https://github.com/chen08209/Clash.Meta>。
- **メインプロジェクト**: FlClash のデスクトップ版と Android 版クライアントで、製品定義、アイコンのベース、クロスプラットフォームのデザイン規約を提供しています: <https://github.com/chen08209/FlClash>。
- **アイコンデザイン**: FlClash の幾何学マーク (紫青色の斜めカプセル 2 つと水色のドット) をベースに、HarmonyOS のスーパーエリプス容器、立体的な光、青いバーを組み合わせています。デザインノートは `APP_ICON_DESIGN.md` と `DEVELOPMENT.md` にあります。
- **システム機能**: HarmonyOS SDK / ArkUI / ArkTS、Ability Kit、Network Kit、ArkTS Kit、Performance Analysis Kit、Core File Kit、さらに API 26 のイマーシブマテリアルと `setAlternateIcon`。
- **データファイル**: `entry/src/main/resources/rawfile/` にある `GEOIP.metadb`、`GEOSITE.dat`、`cacert.pem` は、mihomo/Clash エコシステムのルールデータと CA 証明書のコレクションから取得しています。

## 謝辞

- 安定した拡張性のあるプロキシコアを提供してくれた [mihomo](https://github.com/MetaCubeX/mihomo) と ClashMeta コミュニティに感謝します。
- [FlClash](https://github.com/chen08209/FlClash) のメインプロジェクトとコントリビューターの皆様に感謝します。この移植版はその製品デザインとコアビルド規約に従っています。
- ArkUI のイマーシブマテリアル、VPN 拡張、ライト/ダークリソース対応の参考資料を提供してくれた Huawei HarmonyOS / OpenHarmony のドキュメントとコミュニティに感謝します。
- 実機にアプリをインストールし、VPN 認可、TUN 設定、テーマ切り替えの検証に協力してくれたすべての方に感謝します。

## ライセンス

このプロジェクトは GPL-3.0 ライセンスで配布されています。`oh-package.json5` を参照してください。上流のコアとデータファイルはそれぞれ元のライセンスに従います。
