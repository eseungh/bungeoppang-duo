import SwiftUI

/// iPhone Duo 힌지 포즈 추상화.
/// - `closed`: 외부 5.4" 디스플레이 한 손 모드
/// - `halfFolded`: 랩톱/텐트처럼 반쯤 접힌 상태 (붕어빵 틀 뚜껑 닫기/뒤집기 트리거)
/// - `flat`: 7.6" 내부 디스플레이 완전 펼침 (2분할 카운터 + 틀)
enum FoldPosture: String, Equatable, Sendable {
    case closed
    case halfFolded
    case flat

    var label: String {
        switch self {
        case .closed: return "접힘 (5.4\")"
        case .halfFolded: return "반접힘 (힌지 모드)"
        case .flat: return "펼침 (7.6\")"
        }
    }

    var icon: String {
        switch self {
        case .closed: return "iphone"
        case .halfFolded: return "laptopcomputer"
        case .flat: return "rectangle.split.2x1"
        }
    }
}

/// iOS 27.1+ iPhone Duo ReservedRegion / Hinge API 연동 어댑터.
///
/// Xcode 27.1+ 환경에서는 아래 `detectPosture` 및 `hingeAngle` 훅을
/// Apple의 공식 `ReservedRegion` / hinge-angle SwiftUI API로 교체하면
/// 실제 기기 힌지 각도(예: 120° 이하 -> 다시 155° 이상)에 반응해
/// 붕어빵 틀 뚜껑이 닫히고 동시에 뒤집히는 인터랙션이 동작합니다.
///
/// 예시(iOS 27.1+ SDK):
/// ```swift
/// // @Environment(\.reservedRegions) 등으로 폴드 영역을 읽어
/// // foldGutterWidth를 실제 힌지 폭에 맞게 동적 조정
/// ```
struct FoldAdaptiveWorkspace<LeadingPane: View, TrailingPane: View, CompactBody: View>: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let foldGutterWidth: CGFloat
    let simulatedPosture: FoldPosture?
    let onPostureChange: ((FoldPosture) -> Void)?
    @ViewBuilder let leadingPane: () -> LeadingPane
    @ViewBuilder let trailingPane: () -> TrailingPane
    @ViewBuilder let compactBody: () -> CompactBody

    init(
        foldGutterWidth: CGFloat = 24,
        simulatedPosture: FoldPosture? = nil,
        onPostureChange: ((FoldPosture) -> Void)? = nil,
        @ViewBuilder leadingPane: @escaping () -> LeadingPane,
        @ViewBuilder trailingPane: @escaping () -> TrailingPane,
        @ViewBuilder compactBody: @escaping () -> CompactBody
    ) {
        self.foldGutterWidth = foldGutterWidth
        self.simulatedPosture = simulatedPosture
        self.onPostureChange = onPostureChange
        self.leadingPane = leadingPane
        self.trailingPane = trailingPane
        self.compactBody = compactBody
    }

    var body: some View {
        GeometryReader { proxy in
            let detectedPosture = resolvePosture(width: proxy.size.width)
            let isUnfolded = detectedPosture != .closed

            Group {
                if isUnfolded {
                    if detectedPosture == .halfFolded {
                        // 반접힘 포즈: 상단 손님/보온대 + 하단 붕어빵 틀 (탁상/노트북 스타일)
                        VStack(spacing: 0) {
                            leadingPane()
                                .frame(maxWidth: .infinity, maxHeight: proxy.size.height * 0.44)
                                .padding(.bottom, foldGutterWidth / 2)

                            hingeDivider(isHorizontal: true)

                            trailingPane()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .padding(.top, foldGutterWidth / 2)
                        }
                        .padding(.horizontal, 12)
                    } else {
                        // 완전 펼침(7.6"): 좌측 손님/보온대 + 우측 붕어빵 틀 (책처럼 2분할)
                        HStack(spacing: 0) {
                            leadingPane()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .padding(.trailing, foldGutterWidth / 2)

                            hingeDivider(isHorizontal: false)

                            trailingPane()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .padding(.leading, foldGutterWidth / 2)
                        }
                        .padding(.horizontal, 12)
                    }
                } else {
                    compactBody()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .animation(.snappy(duration: 0.28), value: detectedPosture)
            .onChange(of: detectedPosture, initial: true) { _, newPosture in
                onPostureChange?(newPosture)
            }
        }
    }

    private func resolvePosture(width: CGFloat) -> FoldPosture {
        if let simulatedPosture {
            return simulatedPosture
        }
        return (horizontalSizeClass == .regular && width >= 600) ? .flat : .closed
    }

    private func hingeDivider(isHorizontal: Bool) -> some View {
        Group {
            if isHorizontal {
                HStack(spacing: 8) {
                    Rectangle()
                        .fill(StallTheme.surfaceMuted)
                        .frame(height: 1)
                    Image(systemName: "line.3.horizontal")
                        .font(.caption2)
                        .foregroundStyle(StallTheme.inkSecondary.opacity(0.6))
                    Rectangle()
                        .fill(StallTheme.surfaceMuted)
                        .frame(height: 1)
                }
                .padding(.vertical, 2)
            } else {
                Rectangle()
                    .fill(StallTheme.surfaceMuted.opacity(0.9))
                    .frame(width: 1)
                    .padding(.vertical, 12)
            }
        }
    }
}
