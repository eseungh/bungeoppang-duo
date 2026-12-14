# 붕어빵 듀오 (Bungeoppang Duo)

**iPhone Duo(폴더블)** 폼팩터에 맞춰 설계한 SwiftUI 기반 **붕어빵 타이쿤** 게임입니다.
클라우드(GitHub)에서 코드를 관리하고, 맥북 또는 GitHub Actions(`macos-latest`)에서 자동 빌드·테스트하는 하이브리드 워크플로우를 사용합니다.

## 주요 특징

### 1. iPhone Duo 폴더블 적응형 UI & 힌지 액션
- **펼침 (7.6", Regular Size Class)**: 좌측 **손님 큐·보온대** + 우측 **붕어빵 틀** 2분할 (중앙 힌지 24pt 안전 간격)
- **반접힘 (Half-Folded)**: 상단 **손님/보온대** + 하단 **붕어빵 틀** 탁상형 레이아웃
- **접힘 (5.4", Compact Size Class)**: 상단 실시간 주문 티커 + `틀 / 손님 / 상점` 한 손 플레이
- **폴드 뚜껑 뒤집기 (`hingeFlip`)**: 반접힘 → 펼침 전환(또는 틀 하단 `폴드` 버튼)으로 익은 붕어빵을 한 번에 뒤집습니다.
- **상태 보존**: 모든 게임 상태가 `@Observable GameViewModel`과 순수 Swift 패키지 `BungeoppangCore`에 분리되어 있어, 플레이 중 접고 펼쳐도 타이머와 굽기 진행도가 유지됩니다.

### 2. 사운드 · 햅틱 피드백 (`FeedbackManager`)
- `AudioToolbox` 효과음 + `UIImpactFeedbackGenerator` / `UINotificationFeedbackGenerator` 햅틱 피드백
- 반죽 붓기, 속 채우기, 뒤집기, 폴드 뒤집기, 서빙, 5콤보, 업적 달성, 영업 마감, 경고 상황별 맞춤 큐
- 상단 HUD 및 설정 시트에서 **효과음 / 진동 개별 토글** 가능 (`UserDefaults` 저장)

### 3. 단골 손님 · 업적 · 스테이지 확장
- **영업 스테이지 4종**: `동네 골목` → `대학가 앞`(팁 +15%) → `겨울 야시장`(팁 +30%) → `한강공원`(팁 +50%)
- **단골 손님 도감**: 손님별 하트 레벨(Lv.1~5), 선호 메뉴 주문 확률 상승, 추가 팁 보너스, VIP 하트 배지 표시
- **업적 10종**: 첫 붕어빵, 5/10콤보, 누적 판매, 메뉴 마스터, 단골 확보, 풀옵션 철판, 한강 진출, **폴드 달인** 등 (달성 시 코인 보상 자동 지급)
- **하위 호환 세이브**: 기존 `UserDefaults` 세이브 데이터도 `decodeIfPresent`로 안전하게 로드됩니다.

### 4. 기본 타이쿤 시스템
- **조리 사이클**: 반죽 → 속 넣기 → 앞면 굽기 → 뒤집기 → 뒷면 굽기 → 완성/서빙(또는 보온대 보관)
- **메뉴 해금**: 팥(기본) → 슈크림 → 피자 → 고구마
- **업그레이드**: 틀 확장(4→8칸), 화력 강화, 황금 반죽, 보온기, 알바생 고용(자동 뒤집기)

## 프로젝트 구조

```text
bungeoppang-duo/
├── project.yml                       # XcodeGen 설정 (맥북에서 .xcodeproj 자동 생성)
├── .github/workflows/ios-build.yml   # GitHub Actions macOS 자동 테스트 & 빌드
├── Packages/
│   └── BungeoppangCore/              # 순수 Swift(Foundation) 게임 엔진 + XCTest
│       ├── Package.swift
│       ├── Sources/BungeoppangCore/
│       │   ├── Models.swift
│       │   ├── ProgressionModels.swift
│       │   ├── GameCatalog.swift
│       │   └── TycoonEngine.swift
│       └── Tests/BungeoppangCoreTests/
│           └── TycoonEngineTests.swift
└── App/
    ├── Resources/Info.plist          # 동적 리사이즈(UIRequiresFullScreen=false)
    └── Sources/
        ├── BungeoppangDuoApp.swift
        ├── FeedbackManager.swift
        ├── FoldAdaptiveLayout.swift
        ├── GameViewModel.swift
        ├── Theme.swift
        └── Views/
            ├── RootGameView.swift
            ├── GrillBoardView.swift
            ├── CustomerQueueView.swift
            ├── ShopView.swift
            ├── ProgressionView.swift
            └── DaySummarySheet.swift
```

## 맥북에서 실행하기

```bash
git clone https://github.com/eseungh/bungeoppang-duo.git
cd bungeoppang-duo
brew install xcodegen
xcodegen generate
open BungeoppangDuo.xcodeproj
```

## iOS 27.1+ 공식 API 확장 포인트
`App/Sources/FoldAdaptiveLayout.swift`는 현재 `iOS 17+` 호환 표준 API로 빌드됩니다.
맥북에서 **Xcode 27.1+ / iOS 27.1 SDK**를 사용하는 경우 `FoldAdaptiveWorkspace.resolvePosture`와 `foldGutterWidth`에 `ReservedRegion` / hinge-angle API를 연결하면 실제 기기 힌지 각도가 그대로 반영됩니다.
