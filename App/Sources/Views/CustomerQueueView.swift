import BungeoppangCore
import SwiftUI

struct CustomerQueueView: View {
    @Bindable var viewModel: GameViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                warmRackCard

                Text("대기 손님 (\(viewModel.engine.customers.count)/\(GameCatalog.maxQueueSize))")
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(StallTheme.ink)
                    .padding(.top, 4)

                if viewModel.engine.customers.isEmpty {
                    Text("잠시 후 다음 손님이 찾아옵니다...")
                        .font(.subheadline)
                        .foregroundStyle(StallTheme.inkSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 32)
                        .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 18))
                } else {
                    ForEach(viewModel.engine.customers) { order in
                        CustomerOrderCard(
                            order: order,
                            availableInRack: viewModel.engine.rack[order.filling, default: 0]
                        ) {
                            viewModel.serveCustomer(id: order.id)
                        }
                    }
                }
            }
            .padding(14)
        }
    }

    private var warmRackCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("보온대", systemImage: "takeoutbag.and.cup.and.straw.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(StallTheme.ink)
                Spacer()
                Text("\(viewModel.engine.totalRackCount)/\(viewModel.engine.maxRackCapacity)")
                    .font(.caption.monospacedDigit().weight(.bold))
                    .foregroundStyle(StallTheme.inkSecondary)
            }

            HStack(spacing: 8) {
                ForEach(viewModel.engine.unlockedFillings) { filling in
                    let count = viewModel.engine.rack[filling, default: 0]
                    HStack(spacing: 4) {
                        Text(filling.emoji)
                        Text("\(count)")
                            .font(.subheadline.monospacedDigit().weight(.heavy))
                            .foregroundStyle(count > 0 ? StallTheme.accentOrange : StallTheme.inkSecondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(StallTheme.batterCream.opacity(count > 0 ? 0.9 : 0.35), in: Capsule())
                }
            }
        }
        .padding(12)
        .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 5, y: 2)
    }
}

private struct CustomerOrderCard: View {
    let order: CustomerOrder
    let availableInRack: Int
    let onServe: () -> Void

    var body: some View {
        Button(action: onServe) {
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    Text(order.personaEmoji)
                        .font(.system(size: 32))
                        .padding(8)
                        .background(StallTheme.surfaceMuted.opacity(0.7), in: Circle())

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Text(order.personaName)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(StallTheme.ink)
                            if order.isRegular {
                                Text("♥\(order.regularHeartLevel)")
                                    .font(.caption2.weight(.heavy))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(StallTheme.accentRed, in: Capsule())
                            }
                        }
                        HStack(spacing: 4) {
                            Text(order.filling.emoji)
                            Text("\(order.filling.displayName) \(order.remainingCount)마리")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(StallTheme.accentOrange)
                        }
                    }

                    Spacer()

                    if availableInRack > 0 {
                        Text("전달")
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(StallTheme.accentGreen, in: Capsule())
                    }
                }

                ProgressView(value: order.patienceFraction)
                    .tint(patienceColor)
            }
            .padding(12)
            .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(order.patienceFraction < 0.3 ? StallTheme.accentRed : .clear, lineWidth: 2)
            )
            .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
    }

    private var patienceColor: Color {
        if order.patienceFraction > 0.55 {
            return StallTheme.accentGreen
        } else if order.patienceFraction > 0.3 {
            return StallTheme.goldenCrust
        } else {
            return StallTheme.accentRed
        }
    }
}
