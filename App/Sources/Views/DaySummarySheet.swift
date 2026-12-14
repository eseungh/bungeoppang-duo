import BungeoppangCore
import SwiftUI

struct DaySummarySheet: View {
    let summary: DaySummary
    let bestRevenue: Int
    let onNextDay: () -> Void
    let onOpenShop: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("DAY \(summary.day) 영업 마감!")
                .font(.title2.weight(.heavy))
                .foregroundStyle(StallTheme.ink)

            Text(summary.totalEarned.wonString)
                .font(.system(size: 36, weight: .black, design: .rounded))
                .foregroundStyle(StallTheme.accentOrange)

            VStack(spacing: 8) {
                summaryRow("판매 매출", summary.revenue.wonString)
                summaryRow("팁 & 콤보 보너스", summary.tips.wonString)
                summaryRow("판매 붕어빵", "\(summary.servedCount)마리")
                summaryRow("최고 콤보", "x\(summary.maxCombo)")
                summaryRow("놓친 손님 / 탄 개수", "\(summary.missedCount) / \(summary.burntCount)")
                Divider()
                summaryRow("역대 최고 매출", bestRevenue.wonString, highlight: true)
            }
            .padding(14)
            .background(StallTheme.surfaceMuted.opacity(0.45), in: RoundedRectangle(cornerRadius: 14))

            HStack(spacing: 10) {
                Button(action: onOpenShop) {
                    Text("정비 & 상점")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(StallTheme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(StallTheme.surfaceMuted, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)

                Button(action: onNextDay) {
                    Text("다음 날 시작")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(StallTheme.accentOrange, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(22)
        .frame(maxWidth: 360)
        .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.2), radius: 20, y: 10)
        .padding(20)
    }

    private func summaryRow(_ title: String, _ value: String, highlight: Bool = false) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(StallTheme.inkSecondary)
            Spacer()
            Text(value)
                .font(.subheadline.monospacedDigit().weight(highlight ? .heavy : .semibold))
                .foregroundStyle(highlight ? StallTheme.accentOrange : StallTheme.ink)
        }
    }
}
