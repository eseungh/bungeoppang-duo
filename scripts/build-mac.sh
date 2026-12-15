#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "==> 1/4 최신 코드 확인"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git pull --ff-only origin main || echo "로컬 변경사항이 있어 git pull을 건너뜁니다."
fi

echo "==> 2/4 XcodeGen 확인 및 프로젝트 생성"
if ! command -v xcodegen >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    brew install xcodegen
  else
    echo "XcodeGen이 설치되어 있지 않습니다. 'brew install xcodegen'으로 먼저 설치해주세요."
    exit 1
  fi
fi
xcodegen generate

echo "==> 3/4 BungeoppangCore 단위 테스트 실행"
(cd Packages/BungeoppangCore && swift test --parallel)

echo "==> 4/4 iOS 시뮬레이터 빌드"
xcodebuild \
  -project BungeoppangDuo.xcodeproj \
  -scheme BungeoppangDuo \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build

echo ""
echo "✅ 빌드 완료! Xcode를 여는 중..."
open BungeoppangDuo.xcodeproj
