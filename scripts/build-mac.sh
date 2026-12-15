#!/usr/bin/env bash
set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

# CommandLineTools만 선택된 맥에서도 sudo 없이 Xcode SDK를 자동 인식
if [[ -z "${DEVELOPER_DIR:-}" ]]; then
  ACTIVE_DEV_DIR="$(xcode-select -p 2>/dev/null || true)"
  if [[ "$ACTIVE_DEV_DIR" == *"CommandLineTools"* ]] || [[ -z "$ACTIVE_DEV_DIR" ]]; then
    if [[ -d "/Applications/Xcode-beta.app/Contents/Developer" ]]; then
      export DEVELOPER_DIR="/Applications/Xcode-beta.app/Contents/Developer"
    elif [[ -d "/Applications/Xcode.app/Contents/Developer" ]]; then
      export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
    fi
  fi
fi

echo "==> 1/4 최신 코드 동기화"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git pull --ff-only origin main || echo "로컬 변경사항이 있어 git pull을 건너뜁니다."
fi

echo "==> 2/4 XcodeGen으로 BungeoppangDuo.xcodeproj 생성 및 열기"
if ! command -v xcodegen >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    echo "XcodeGen 설치 중..."
    brew install xcodegen
  else
    echo "❌ Homebrew/XcodeGen을 찾을 수 없습니다. 먼저 Homebrew 설치 후 'brew install xcodegen'을 실행해주세요."
    exit 1
  fi
fi

xcodegen generate
echo "📂 Xcode에서 BungeoppangDuo.xcodeproj를 엽니다..."
open "$ROOT_DIR/BungeoppangDuo.xcodeproj"

echo "==> 3/4 BungeoppangCore 단위 테스트 실행"
(cd Packages/BungeoppangCore && swift test --parallel)

echo "==> 4/4 iOS 시뮬레이터 빌드 검증"
xcodebuild \
  -project BungeoppangDuo.xcodeproj \
  -scheme BungeoppangDuo \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build

echo ""
echo "✅ 테스트 & 시뮬레이터 빌드 성공! 열려 있는 Xcode에서 시뮬레이터(예: iPhone Duo)를 고르고 Cmd + R을 눌러 실행하세요."
