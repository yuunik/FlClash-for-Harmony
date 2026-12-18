# FlClash-for-Harmony

> 언어: [English](README.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | **한국어**

| 어두운 모드 아이콘 | 밝은 모드 아이콘 |
| :---: | :---: |
| <img src="AppScope/resources/base/media/app_icon.png" width="160" alt="FlClash-for-Harmony 어두운 모드 아이콘"> | <img src="AppScope/resources/base/media/app_icon_light.png" width="160" alt="FlClash-for-Harmony 밝은 모드 아이콘"> |

FlClash-for-Harmony는 FlClash의 네이티브 HarmonyOS NEXT 클라이언트입니다. 크로스 플랫폼 셸이 아니라, UI, Ability, VPN 서비스를 HarmonyOS Kit에 대해 직접 작성했으며 ClashMeta Go 코어는 NAPI 브리지를 통해 호출합니다.

- 플랫폼: HarmonyOS NEXT, SDK API 26 / HarmonyOS 26.0.0.
- 기술 스택: ArkTS + ArkUI + Stage 모델 + `VpnExtensionAbility` + CMake/NAPI.
- 라이선스: GPL-3.0 (`oh-package.json5` 참조).

## 기능

- **네이티브 VPN 터널**: `VpnExtensionAbility`를 통해 TUN을 생성하고 socket protector 콜백을 Go 코어에 전달하며, API 26 승인 흐름과 런타임 관찰을 지원합니다.
- **프로필 관리**: URL 구독, 로컬 파일, YAML 텍스트 또는 클립보드 내용을 가져오고, 프로필을 전환·업데이트·삭제하며, 그룹별 노드 선택을 기억합니다.
- **프록시 제어**: 정책 그룹 탭 또는 그룹화된 목록, 노드 지연 테스트, 지연 또는 이름순 정렬, 시간 초과 노드 숨기기, 카드 크기 전환을 지원합니다.
- **대시보드**: 실시간 트래픽, 가동 시간, 외부 연결 정보, 아웃바운드 모드, 서비스 연결 확인, 프로필 전환, 메모리 상세 정보, 편집 가능한 카드 레이아웃을 제공합니다.
- **도구 모음**: 요청 추적, GEOIP/GEOSITE 리소스, 로그, 테마, 앱별 접근 제어, 백업 및 복원, 고급 네트워크 설정, 일반 설정, 개발자 진단, 정보 페이지를 제공합니다.
- **어두운 테마와 밝은 테마**: 앱 내 색상, 시스템 시작 창, 스플래시 애니메이션, 런처 아이콘이 모두 색상 모드를 따릅니다. 어두운 모드는 검은색 아이콘을 유지하고, 밝은 모드는 흰색 배경 아이콘을 사용합니다.
- **로컬 데이터**: 프로필, 규칙 데이터, 노드 선택은 앱 샌드박스에 저장되며 시스템 VPN 프로필 목록에는 기록되지 않습니다.

## 아이콘과 스플래시 화면

아이콘과 스플래시 화면은 색상 모드를 따릅니다. 어두운 모드는 기존 검은색 아이콘과 어두운 그라데이션 스플래시를 유지하고, 밝은 모드는 중립 배경만 흰색으로 반전하며 보라색-파란색 그래픽은 그대로 두고 흰색 링을 가시성을 위해 검은색으로 변경합니다.

| 용도 | 어두운 모드 리소스 | 밝은 모드 리소스 |
| :--- | :--- | :--- |
| 기본 런처 아이콘 | `AppScope/resources/base/media/app_icon.png` | `AppScope/resources/base/media/app_icon_light.png` (대체 아이콘) |
| Entry 아이콘 | `entry/src/main/resources/dark/media/app_icon.png` | `entry/src/main/resources/base/media/app_icon.png` |
| 스플래시 전경 | `entry/src/main/resources/dark/media/splash_icon.png` | `entry/src/main/resources/base/media/splash_icon.png` |
| 시작 창 배경 | `entry/src/main/resources/dark/element/color.json` | `entry/src/main/resources/base/element/color.json` |

런처 아이콘은 API 26에서 `bundleManager.setAlternateIcon`을 통해 전환됩니다. 어두운 모드에서는 대체 아이콘을 해제하여 기본 검은색 아이콘으로 돌아가고, 밝은 모드에서는 `light` 대체 아이콘을 활성화합니다. 스플래시 그라데이션은 `$r('app.color.splash_background_*')`에 의해 구동되며, 리소스 한정자가 밝은 팔레트 또는 어두운 팔레트를 선택합니다.

## 디렉터리 구조

```text
ohos/
├── AppScope/                        앱 수준 구성, 아이콘, 이름
│   ├── app.json5                    번들 이름, 버전, 기본 아이콘, alternateIcons
│   └── resources/                   앱 수준 base/dark 리소스
├── build-profile.json5              프로젝트 빌드 구성 (API 26 / HarmonyOS 26.0.0)
├── hvigorfile.ts                    프로젝트 hvigor 스크립트
├── hvigor/hvigor-config.json5       hvigor 설정
├── oh-package.json5                 패키지 정보, 버전, 라이선스
├── scripts/build_core.ps1           OpenHarmony arm64 Go 코어 교차 컴파일
└── entry/                           주 HAP 모듈
    ├── build-profile.json5          모듈 빌드 구성
    ├── hvigorfile.ts                모듈 hvigor 스크립트
    ├── obfuscation-rules.txt        릴리스 난독화 규칙
    └── src/main/
        ├── module.json5             Ability, VPN 확장, 권한
        ├── cpp/                     NAPI C++ 브리지 및 타입 선언
        │   ├── CMakeLists.txt
        │   ├── napi_init.cpp        invokeMethod 노출
        │   └── types/libflclashcore/
        ├── ets/
        │   ├── entryability/        EntryAbility (UI 진입점)
        │   ├── vpnability/          FlClashVpnAbility (VPN 확장)
        │   ├── common/              상수, 테마, 글리프, 이벤트
        │   ├── model/               데이터 모델
        │   ├── core/                CoreBridge, ProfileManager, VpnController
        │   ├── store/               관찰 가능한 앱 상태
        │   ├── views/               페이지 및 컴포넌트
        │   └── pages/Index.ets      하단 탐색 및 페이지 구성
        └── resources/               문자열, 색상, 아이콘, 경로, 데이터 파일
```

## 빠른 시작

### 요구 사항

- HarmonyOS SDK API 26 (HarmonyOS 26.0.0)이 설치된 DevEco Studio.
- 정상 동작하는 hvigor 명령줄 도구 (DevEco Studio에 포함).
- Go 코어를 다시 빌드하려면 추가로 다음이 필요합니다.
  - 전체 FlClash 작업 공간에 있는 `core/Clash.Meta` 서브모듈 (FlClash fork);
  - `openharmony/arm64`를 지원하는 HarmonyOS Go fork. 일반 Go는 `initial-exec` TLS 재배치를 생성하며, HarmonyOS의 musl은 라이브러리가 `dlopen`될 때 이를 거부합니다.

### Go 코어 준비

이 저장소에는 이미 미리 빌드된 `entry/libs/arm64-v8a/libflclash_core.so`가 포함되어 있어 일반 빌드에서 바로 사용할 수 있습니다. 소스에서 다시 빌드하려면 이 저장소를 전체 FlClash 작업 공간의 `ohos/` 디렉터리로 배치한 뒤 작업 공간 루트에서 다음을 실행하세요.

```powershell
./ohos/scripts/build_core.ps1 -SdkHome "$env:DEVECO_SDK_HOME"
```

Go가 `PATH`에 없으면 `-GoBin`으로 HarmonyOS Go fork를 가리키세요. 스크립트는 `openharmony/arm64` 대상을 확인하고 OHOS clang/sysroot를 호출하며 `llvm-readelf`로 `initial-exec` TLS 재배치를 걸러냅니다. 출력물은 `entry/libs/arm64-v8a/libflclash_core.so`를 덮어씁니다. 다시 빌드한 후 업데이트된 라이브러리를 커밋하세요.

### HAP 빌드

`ohos/` 디렉터리에서 실행하세요.

```bash
hvigorw --mode module -p module=entry@default -p product=default -p requiredDeviceType=phone assembleHap
```

`hvigorw`가 `PATH`에 없으면 DevEco Studio에 포함된 스크립트를 호출하세요.

```bash
node <DevEco Studio>/tools/hvigor/bin/hvigorw.js \
  --mode module -p module=entry@default -p product=default \
  -p requiredDeviceType=phone assembleHap
```

일부 관리형 환경에서는 hvigor 데몬이 차단될 수 있습니다. 이 경우 `--no-daemon`을 추가하세요.

출력물은 `entry/build/default/outputs/default/entry-default-unsigned.hap`입니다. DevEco Studio의 자동 디버그 서명을 사용하거나 `build-profile.json5`에 AppGallery Connect 서명 자료를 구성하세요. 서명 구성은 Git에 저장되지 않습니다.

## 사용 가이드

### 1. 실행 및 VPN

1. 스플래시 애니메이션이 먼저 표시된 후 대시보드가 나타납니다.
2. 대시보드에서 시작 버튼을 누릅니다. API 26 VPN 동의 대화상자가 표시되며, 확인하면 상태가 `STARTING`에서 `RUNNING`으로 바뀝니다.
3. 다시 누르면 중지됩니다. 코어에 오류가 생기면 대시보드에 오류 범주, 즉 프로필 문제 또는 소프트웨어 오류가 표시됩니다.
4. 상단 상태 영역에는 외부 연결 탐색 결과, 가동 시간, 통신사/ASN이 표시됩니다. 개발자 모드에서는 외부 연결 진단과 GC를 사용할 수 있습니다.

### 2. 프로필

1. 프로필 탭을 열고 오른쪽 상단의 `+`를 눌러 프로필을 추가합니다.
2. URL, 텍스트 또는 파일로 가져올 수 있으며, 클립보드 내용도 구독 링크 또는 YAML로 인식할 수 있습니다.
3. 프로필 카드의 ‘더 보기’를 눌러 현재 프로필로 설정, YAML 편집, 원격 구독 업데이트, 구독 링크 복사 또는 삭제를 할 수 있습니다.
4. 카드의 동기화 버튼은 해당 구독만 업데이트하고, 상단 동기화 버튼은 모든 구독을 업데이트하며, 정렬 버튼은 프로필 순서를 변경합니다.

### 3. 프록시

1. 프록시 탭을 엽니다. 상단 탭으로 정책 그룹을 전환하고, 설정 버튼으로 탭 보기와 그룹화된 목록 보기를 전환하거나 정렬 방식과 카드 크기를 변경한 뒤 ‘시간 초과 노드 숨기기’를 켤 수 있습니다.
2. 노드 카드를 눌러 선택하고, 지연 레이블을 눌러 해당 노드만 테스트합니다.
3. 목록을 아래로 당기거나 번개 버튼을 누르면 전체 그룹을 테스트하고, 위치 버튼을 누르면 현재 선택된 노드로 스크롤합니다.
4. 테스트하지 않은 지연은 번개 아이콘으로 표시되고, 시간 초과는 ‘시간 초과’로 표시됩니다. 테스트 결과는 백그라운드 스냅샷으로 덮어써지지 않습니다.

### 4. 대시보드

1. 오른쪽 상단의 편집 버튼을 눌러 편집 모드로 들어가 카드를 숨기거나 복원하고, 완료되면 ‘완료’를 누릅니다.
2. 실시간 속도, 아웃바운드 모드, 현재 프로필, 프록시 그룹 요약, 내부 IP, 코어 메모리를 확인할 수 있습니다.
3. 서비스 연결 상태 카드는 여러 일반 서비스를 한 번에 확인하고, 프로필 카드는 프로필을 빠르게 전환하며, 메모리 카드는 상세 사용량을 표시합니다.

### 5. 도구

- **요청**: 실시간 연결 추적, 일치한 규칙, 연결 관리.
- **리소스**: GEOIP / GEOSITE 데이터베이스 및 외부 규칙 세트.
- **로그**: 수준별 필터링이 가능한 실시간 코어 로그.
- **설정**: 테마 (시스템 따름/밝게/어둡게, 순수 검정, 강조 색상, 리퀴드 글래스), 앱별 접근 제어, 백업 및 복원, 고급 네트워크 설정, 일반 설정, 면책 조항, 개발자 모드, 정보 페이지.

### 6. 테마와 아이콘

1. 도구 → 테마를 열고 시스템 따름, 밝게 또는 어둡게를 선택합니다.
2. 색상 모드를 변경하면 앱 내 색상, 시작 창, 스플래시 그라데이션, 런처 아이콘이 함께 바뀝니다.
3. 어두운 모드는 검은색 아이콘을 사용하고, 밝은 모드는 흰색 배경 아이콘을 사용합니다. 그래픽 자체는 동일하게 유지됩니다.

## 코드 및 출처 참조

- **Go 코어**: ClashMeta / mihomo의 FlClash fork이며 전체 작업 공간의 `core/Clash.Meta`에 있습니다. 이 저장소는 `entry/src/main/cpp/napi_init.cpp`와 `entry/src/main/ets/core/CoreBridge.ets`를 통해 이를 호출합니다. 업스트림 프로젝트: <https://github.com/MetaCubeX/mihomo>, <https://github.com/chen08209/Clash.Meta>.
- **주 프로젝트**: FlClash 데스크톱 및 Android 클라이언트로, 제품 정의, 아이콘 원형, 크로스 플랫폼 디자인 규칙을 제공합니다: <https://github.com/chen08209/FlClash>.
- **아이콘 디자인**: FlClash 기하학적 마크 (보라색-파란색 대각선 캡슐 두 개와 하늘색 점)를 기반으로 HarmonyOS 슈퍼엘립스 컨테이너, 공간감 있는 조명, 파란색 막대를 결합했습니다. 디자인 기록은 `APP_ICON_DESIGN.md`와 `DEVELOPMENT.md`에 있습니다.
- **시스템 기능**: HarmonyOS SDK / ArkUI / ArkTS, Ability Kit, Network Kit, ArkTS Kit, Performance Analysis Kit, Core File Kit, 그리고 API 26 몰입형 머티리얼과 `setAlternateIcon`.
- **데이터 파일**: `entry/src/main/resources/rawfile/`에 있는 `GEOIP.metadb`, `GEOSITE.dat`, `cacert.pem`은 mihomo/Clash 생태계의 규칙 데이터와 CA 인증서 모음에서 가져왔습니다.

## 감사의 글

- 안정적이고 확장 가능한 프록시 코어를 제공한 [mihomo](https://github.com/MetaCubeX/mihomo)와 ClashMeta 커뮤니티에 감사합니다.
- [FlClash](https://github.com/chen08209/FlClash) 주 프로젝트와 기여자 여러분께 감사합니다. 이 이식판은 해당 프로젝트의 제품 디자인과 코어 빌드 규칙을 따릅니다.
- ArkUI 몰입형 머티리얼, VPN 확장, 밝은/어두운 리소스 대응에 관한 참고 자료를 제공한 Huawei HarmonyOS / OpenHarmony 문서와 커뮤니티에 감사합니다.
- 실제 기기에 앱을 설치하고 VPN 승인, TUN 설정, 테마 전환 검증에 도움을 준 모든 분께 감사합니다.

## 라이선스

이 프로젝트는 GPL-3.0 라이선스로 배포됩니다. 자세한 내용은 `oh-package.json5`를 참조하세요. 업스트림 코어와 데이터 파일은 각각 원래 라이선스를 따릅니다.
