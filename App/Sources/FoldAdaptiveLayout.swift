import SwiftUI

/// iPhone Duo (폴더블) 대응 레이아웃 어댑터.
/// - 펼친 내부 디스플레이(7.6", Regular Size Class): 좌(손님/보온대) + 우(붕어빵 틀) 2분할.
///   중앙 힌지(폴드) 영역에 버튼이 겹치지 않도록 안전한 간격(`foldGutterWidth`)을 확보합니다.
/// - 접힌 외부 디스플레이(5.4", Compact Size Class): 한 손 플레이를 위한 단일 패널 + 상단 주문 티커.
///
/// NOTE: Xcode 27.1+ / iOS 27.1 SDK 환경에서는 이 컨테이너에
/// `ReservedRegion` 및 힌지 각도(예: 살짝 접어 붕어빵 틀 뚜껑 닫기) API를 연결할 수 있습니다.
struct FoldAdaptiveWorkspace<LeadingPane: View, TrailingPane: View, CompactBody: View>: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let foldGutterWidth: CGFloat
    @ViewBuilder let leadingPane: () -> LeadingPane
    @ViewBuilder let trailingPane: () -> TrailingPane
    @ViewBuilder let compactBody: () -> CompactBody

    init(
        foldGutterWidth: CGFloat = 24,
        @ViewBuilder leadingPane: @escaping () -> LeadingPane,
        @ViewBuilder trailingPane: @escaping () -> TrailingPane,
        @ViewBuilder compactBody: @escaping () -> CompactBody
    ) {
        self.foldGutterWidth = foldGutterWidth
        self.leadingPane = leadingPane
        self.trailingPane = trailingPane
        self.compactBody = compactBody
    }

    var body: some View {
        GeometryReader { proxy in
            let isUnfolded = horizontalSizeClass == .regular && proxy.size.width >= 600

            if isUnfolded {
                HStack(spacing: 0) {
                    leadingPane()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.trailing, foldGutterWidth / 2)

                    Rectangle()
                        .fill(StallTheme.surfaceMuted.opacity(0.9))
                        .frame(width: 1)
                        .padding(.vertical, 12)

                    trailingPane()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.leading, foldGutterWidth / 2)
                }
                .padding(.horizontal, 12)
                .animation(.snappy(duration: 0.25), value: isUnfolded)
            } else {
                compactBody()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .animation(.snappy(duration: 0.25), value: isUnfolded)
            }
        }
    }
}
