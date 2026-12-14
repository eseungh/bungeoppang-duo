# 붕어빵 듀오 (Bungeoppang Duo)

**iPhone Duo(폴더블)** 폼팩터에 맞춰 설계한 SwiftUI 기반 **붕어빵 타이쿤** 게임입니다.
클라우드(GitHub)에서 코드를 관리하고, 맥북 또는 GitHub Actions(`macos-latest`)에서 자동 빌드·테스트하는 하이브리드 워크플로우를 사용합니다.

## 주요 특징

### iPhone Duo 폴더블 적응형 UI
- **펼친 내부 디스플레이 (7.6", Regular Size Class)**
  - **좌측 패널**: 대기 손님 큐(인내심 게이지), 보온대 현황, 주문 전달
  - **우측 패널**: 붕어빵 틀(최대 8칸), 반죽/속 선택 바, 일괄 작업 버튼
  - 중앙 힌지(폴드) 영역에 터치 요소가 겹치지 않도록 **24pt 폴드 안전 여백**을 둡니다.
- **접힌 외부 디스플레이 (5.4", Compact Size Class)**
  - 상단 실시간 주문 티커 + `틀 / 손님 / 상점` 세그먼트 전환으로 한 손 플레이 가능
- **상태 보존**: 모든 게임 상태가 `@Observable GameViewModel`과 순수 Swift 패키지 `BungeoppangCore`에 분리되어 있어, 플레이 도중 기기를 접거나 펼쳐도 타이머와 굽기 진행도가 그대로 유지됩니다.

### 타이쿤 시스템
- **조리 사이클**: 반죽 붓기 → 속 채우기 → 앞면 굽기 → 뒤집기 → 뒷면 굽기 → 완성/서빙(또는 보온대 보관)
- **메뉴 해금**: 팥(기본) → 슈크림 → 피자 → 고구마
- **업그레이드**: 틀 확장(4→8칸), 화력 강화, 황금 반죽(판매가 상승), 보온기(타는 시간 완화), 알바생 고용(자동 뒤집기)
- **영업일 & 저장**: 90초 하루 영업 마감 리포트, 콤보/팁 보너스, 평점, `UserDefaults` 자동 저장

## 프로젝트 구조

```text
bungeoppang-duo/
├── project.yml                       # XcodeGen 설정 (맥북에서 .xcodeproj 자동 생성)
├── .github/workflows/ios-build.yml   # GitHub Actions macOS 자동 테스트 & 빌드
├── Packages/
│   └── BungeoppangCore/              # 순수 Swift(Foundation) 게임 엔진 + XCTest
│       ├── Package.swift
│       ├── Sources/BungeoppangCore/
│       └── Tests/BungeoppangCoreTests/
└── App/
    ├── Resources/Info.plist          # 동적 리사이즈(UIRequiresFullScreen=false)
    └── Sources/                      # SwiftUI UI, FoldAdaptiveLayout, ViewModel
```

## 맥북에서 실행하기

```bash
git clone https://github.com/eseungh/bungeoppang-duo.git
cd bungeoppang-duo

# XcodeGen이 없다면 최초 1회 설치
brew install xcodegen

# .xcodeproj 자동 생성 후 Xcode 실행
xcodegen generate
open BungeoppangDuo.xcodeproj
```

Xcode에서 `iPhone Duo` 시뮬레이터(또는 실기기)를 선택하고 `Cmd + R`로 실행하세요.

## iOS 27.1+ 확장 포인트
`App/Sources/FoldAdaptiveLayout.swift`는 현재 `iOS 17+` 호환 표준 API(`horizontalSizeClass`, `GeometryReader`)로 동작하도록 작성되어 있습니다.
맥북에서 **Xcode 27.1+ / iOS 27.1 SDK**를 사용하는 경우 다음 확장을 쉽게 붙일 수 있습니다.
- `ReservedRegion` API로 힌지·시스템 바 영역 정밀 회피
- 힌지 각도 센서를 이용해 **화면을 살짝 접었다 펴서 붕어빵 틀 뚜껑을 닫고 여는 제스처**
- `Device Hub`에서 접힘/반접힘/펼침 포즈별 UI 검증

## CI/CD (GitHub Actions)
`main` 브렌치에 푸시하거나 PR을 열면 자동으로:
1. `BungeoppangCore` SwiftPM 단위 테스트 (`swift test`) 실행
2. `xcodegen generate`로 프로젝트 생성
3. `xcodebuild`로 iOS 시뮬레이터 빌드 검증
