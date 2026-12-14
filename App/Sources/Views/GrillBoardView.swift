import BungeoppangCore
import SwiftUI

struct GrillBoardView: View {
    @Bindable var viewModel: GameViewModel

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                fillingSelectorBar

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(viewModel.engine.molds) { slot in
                        MoldSlotCard(slot: slot) {
                            viewModel.tapMold(id: slot.id)
                        }
                    }
                }
                .padding(14)
                .background(StallTheme.ironDark, in: RoundedRectangle(cornerRadius: 22))
                .shadow(color: .black.opacity(0.18), radius: 10, y: 5)

                quickActionsBar
            }
            .padding(14)
        }
    }

    private var fillingSelectorBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Filling.allCases) { filling in
                    let unlocked = viewModel.engine.isUnlocked(filling)
                    let selected = viewModel.engine.selectedFilling == filling

                    Button {
                        if unlocked {
                            viewModel.selectFilling(filling)
                        } else {
                            viewModel.isShopSheetPresented = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(unlocked ? filling.emoji : "🔒")
                            Text(filling.displayName)
                                .font(.subheadline.weight(.bold))
                            if unlocked {
                                Text(viewModel.engine.price(for: filling).wonString)
                                    .font(.caption2.monospacedDigit())
                                    .opacity(0.8)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .foregroundStyle(selected ? .white : StallTheme.ink)
                        .background(
                            selected
                                ? StallTheme.accentOrange
                                : (unlocked ? StallTheme.surface : StallTheme.surfaceMuted.opacity(0.7)),
                            in: Capsule()
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var quickActionsBar: some View {
        HStack(spacing: 8) {
            Button {
                viewModel.pourAllEmptyMolds()
            } label: {
                Label("일괄", systemImage: "drop.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(StallTheme.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(StallTheme.batterCream, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)

            Button {
                viewModel.flipAllReadyMolds()
            } label: {
                Label("뒤집기", systemImage: "arrow.triangle.2.circlepath")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(StallTheme.crispyAmber, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)

            Button {
                viewModel.triggerHingeFlip()
            } label: {
                Label("폴드", systemImage: "rectangle.split.2x1.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(StallTheme.ironDark, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("폴드 힌지 액션으로 뒤집기")
        }
    }
}

private struct MoldSlotCard: View {
    let slot: MoldSlot
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(backgroundColor)
                        .frame(height: 92)

                    VStack(spacing: 4) {
                        Text(centerIcon)
                            .font(.system(size: 32))
                        Text(statusLabel)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(labelColor)
                    }
                }

                ProgressView(value: progressValue)
                    .tint(progressTint)
                    .opacity(showsProgress ? 1 : 0)
            }
            .padding(8)
            .background(StallTheme.ironMid, in: RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(borderColor, lineWidth: isActionUrgent ? 2.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var backgroundColor: Color {
        switch slot.state {
        case .empty: return StallTheme.ironDark.opacity(0.65)
        case .batterPoured: return StallTheme.batterCream
        case .cookingFront: return StallTheme.batterCream.opacity(0.92)
        case .readyToFlip: return StallTheme.goldenCrust
        case .cookingBack: return StallTheme.goldenCrust.opacity(0.88)
        case .goldenReady: return StallTheme.crispyAmber
        case .burnt: return StallTheme.burntChar
        }
    }

    private var centerIcon: String {
        switch slot.state {
        case .empty: return "➕"
        case .batterPoured: return "🥣"
        case let .cookingFront(filling, _): return filling.emoji
        case .readyToFlip: return "🔄"
        case let .cookingBack(filling, _): return filling.emoji
        case .goldenReady: return "🐟"
        case .burnt: return "💨"
        }
    }

    private var statusLabel: String {
        switch slot.state {
        case .empty: return "반죽 붓기"
        case .batterPoured: return "속 넣기"
        case let .cookingFront(filling, _): return "\(filling.displayName) 굽는 중"
        case .readyToFlip: return "지금 뒤집기!"
        case let .cookingBack(filling, _): return "뒷면 굽는 중"
        case let .goldenReady(filling, _): return "\(filling.displayName) 완성!"
        case .burnt: return "탔어요 (정리)"
        }
    }

    private var labelColor: Color {
        switch slot.state {
        case .empty, .burnt, .readyToFlip, .goldenReady:
            return .white
        case .batterPoured, .cookingFront, .cookingBack:
            return StallTheme.ink
        }
    }

    private var borderColor: Color {
        switch slot.state {
        case .readyToFlip: return .yellow
        case .goldenReady: return StallTheme.batterCream
        case .burnt: return StallTheme.accentRed
        default: return .white.opacity(0.08)
        }
    }

    private var isActionUrgent: Bool {
        slot.state.isReadyToFlip || slot.state.isReadyToServe || slot.state.isBurnt
    }

    private var showsProgress: Bool {
        switch slot.state {
        case .cookingFront, .cookingBack, .readyToFlip, .goldenReady:
            return true
        default:
            return false
        }
    }

    private var progressValue: Double {
        switch slot.state {
        case let .cookingFront(_, progress), let .cookingBack(_, progress):
            return min(1, max(0, progress))
        case let .readyToFlip(_, waitElapsed):
            return max(0, 1 - waitElapsed / GameCatalog.baseFlipWindowSeconds)
        case let .goldenReady(_, waitElapsed):
            return max(0, 1 - waitElapsed / GameCatalog.baseGoldenWindowSeconds)
        default:
            return 0
        }
    }

    private var progressTint: Color {
        switch slot.state {
        case .cookingFront, .cookingBack: return StallTheme.accentOrange
        case .readyToFlip: return .yellow
        case .goldenReady: return StallTheme.accentGreen
        default: return .clear
        }
    }
}
