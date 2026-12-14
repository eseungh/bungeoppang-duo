import BungeoppangCore
import SwiftUI

struct ShopView: View {
    @Bindable var viewModel: GameViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("보유 코인")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(StallTheme.inkSecondary)
                    Spacer()
                    Text(viewModel.engine.coins.wonString)
                        .font(.title3.monospacedDigit().weight(.heavy))
                        .foregroundStyle(StallTheme.accentOrange)
                }
                .padding(14)
                .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 16))

                sectionHeader("메뉴 해금")

                ForEach(Filling.allCases.filter { $0 != .redBean }) { filling in
                    let unlocked = viewModel.engine.isUnlocked(filling)
                    let affordable = viewModel.engine.coins >= filling.unlockCost

                    HStack(spacing: 12) {
                        Text(filling.emoji)
                            .font(.title2)
                            .frame(width: 40, height: 40)
                            .background(StallTheme.batterCream, in: Circle())

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(filling.displayName) 붕어빵")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(StallTheme.ink)
                            Text("기본가 \(filling.basePrice.wonString)")
                                .font(.caption)
                                .foregroundStyle(StallTheme.inkSecondary)
                        }

                        Spacer()

                        if unlocked {
                            Text("해금됨")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(StallTheme.accentGreen)
                        } else {
                            Button {
                                viewModel.unlockFilling(filling)
                            } label: {
                                Text(filling.unlockCost.wonString)
                                    .font(.caption.monospacedDigit().weight(.heavy))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        affordable ? StallTheme.accentOrange : Color.gray.opacity(0.45),
                                        in: Capsule()
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(!affordable)
                        }
                    }
                    .padding(12)
                    .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                }

                sectionHeader("포장마차 업그레이드")

                ForEach(UpgradeKind.allCases) { kind in
                    let level = viewModel.engine.upgradeLevel(kind)
                    let isMax = level >= kind.maxLevel
                    let cost = kind.cost(forCurrentLevel: level)
                    let affordable = viewModel.engine.coins >= cost

                    HStack(spacing: 12) {
                        Image(systemName: kind.icon)
                            .font(.headline)
                            .foregroundStyle(StallTheme.accentOrange)
                            .frame(width: 40, height: 40)
                            .background(StallTheme.batterCream.opacity(0.75), in: RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(kind.title) Lv.\(level)/\(kind.maxLevel)")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(StallTheme.ink)
                            Text(kind.subtitle)
                                .font(.caption)
                                .foregroundStyle(StallTheme.inkSecondary)
                        }

                        Spacer()

                        if isMax {
                            Text("MAX")
                                .font(.caption.weight(.heavy))
                                .foregroundStyle(StallTheme.accentGreen)
                        } else {
                            Button {
                                viewModel.purchaseUpgrade(kind)
                            } label: {
                                Text(cost.wonString)
                                    .font(.caption.monospacedDigit().weight(.heavy))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        affordable ? StallTheme.crispyAmber : Color.gray.opacity(0.45),
                                        in: Capsule()
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(!affordable)
                        }
                    }
                    .padding(12)
                    .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .padding(14)
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.subheadline.weight(.heavy))
            .foregroundStyle(StallTheme.ink)
            .padding(.top, 4)
    }
}
