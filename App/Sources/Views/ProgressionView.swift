import BungeoppangCore
import SwiftUI

struct ProgressionView: View {
    @Bindable var viewModel: GameViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                audioAndFoldSection
                stageSection
                regularsSection
                achievementsSection
            }
            .padding(16)
        }
        .background(StallTheme.background)
    }

    // MARK: - Audio, Haptics & Hinge Controls

    private var audioAndFoldSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("사운드 · 햅틱 · 폴드")

            VStack(spacing: 10) {
                Toggle(isOn: Binding(
                    get: { viewModel.isSoundEnabled },
                    set: { viewModel.isSoundEnabled = $0 }
                )) {
                    Label("효과음 (AudioToolbox)", systemImage: "speaker.wave.2.fill")
                        .font(.subheadline.weight(.semibold))
                }
                .tint(StallTheme.accentOrange)

                Divider()

                Toggle(isOn: Binding(
                    get: { viewModel.isHapticsEnabled },
                    set: { viewModel.isHapticsEnabled = $0 }
                )) {
                    Label("진동 햅틱 피드백", systemImage: "iphone.radiowaves.left.and.right")
                        .font(.subheadline.weight(.semibold))
                }
                .tint(StallTheme.accentOrange)

                Divider()

                HStack {
                    Label("현재 포즈: \(viewModel.currentPosture.label)", systemImage: viewModel.currentPosture.icon)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(StallTheme.ink)
                    Spacer()
                    Button("포즈 전환") {
                        viewModel.cycleSimulatedPosture()
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(StallTheme.ironMid, in: Capsule())
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Stages

    private var stageSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionHeader("영업 스테이지")
                Spacer()
                Text("누적 판매 \(viewModel.engine.totalServedAllTime)마리")
                    .font(.caption.monospacedDigit().weight(.bold))
                    .foregroundStyle(StallTheme.inkSecondary)
            }

            ForEach(StallStage.allCases) { stage in
                let unlocked = viewModel.engine.isStageUnlocked(stage)
                let selected = viewModel.engine.currentStage == stage

                Button {
                    viewModel.selectStage(stage)
                } label: {
                    HStack(spacing: 12) {
                        Text(unlocked ? stage.emoji : "🔒")
                            .font(.title2)
                            .frame(width: 42, height: 42)
                            .background(
                                selected ? StallTheme.accentOrange.opacity(0.2) : StallTheme.surfaceMuted.opacity(0.6),
                                in: RoundedRectangle(cornerRadius: 12)
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            Text(stage.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(StallTheme.ink)
                            Text(unlocked ? stage.subtitle : "누적 \(stage.requiredTotalServed)마리 판매 시 해금")
                                .font(.caption)
                                .foregroundStyle(StallTheme.inkSecondary)
                        }

                        Spacer()

                        if selected {
                            Text("영업 중")
                                .font(.caption.weight(.heavy))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(StallTheme.accentOrange, in: Capsule())
                        }
                    }
                    .padding(12)
                    .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(selected ? StallTheme.accentOrange : .clear, lineWidth: 2)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Regulars

    private var regularsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("단골 손님 도감")

            let regulars = viewModel.engine.sortedRegulars()
            if regulars.isEmpty {
                Text("영업을 시작해 단골 손님을 모아보세요!")
                    .font(.caption)
                    .foregroundStyle(StallTheme.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 16))
            } else {
                ForEach(regulars, id: \.personaName) { reg in
                    HStack(spacing: 12) {
                        Text(reg.personaEmoji)
                            .font(.title2)
                            .frame(width: 42, height: 42)
                            .background(StallTheme.batterCream.opacity(0.65), in: Circle())

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(reg.personaName)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(StallTheme.ink)
                                Text(String(repeating: "♥", count: reg.heartLevel))
                                    .font(.caption2)
                                    .foregroundStyle(StallTheme.accentRed)
                            }
                            Text("선호: \(reg.favoriteFilling.emoji) \(reg.favoriteFilling.displayName) · 방문 \(reg.servedCount)회")
                                .font(.caption)
                                .foregroundStyle(StallTheme.inkSecondary)
                        }

                        Spacer()

                        Text("팁 x\(String(format: "%.2f", reg.tipMultiplier))")
                            .font(.caption.monospacedDigit().weight(.heavy))
                            .foregroundStyle(StallTheme.accentGreen)
                    }
                    .padding(12)
                    .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }

    // MARK: - Achievements

    private var achievementsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionHeader("업적")
                Spacer()
                Text("\(viewModel.engine.unlockedAchievements.count)/\(AchievementID.allCases.count)")
                    .font(.caption.monospacedDigit().weight(.bold))
                    .foregroundStyle(StallTheme.accentOrange)
            }

            ForEach(AchievementID.allCases) { id in
                let unlocked = viewModel.engine.isAchievementUnlocked(id)

                HStack(spacing: 12) {
                    Image(systemName: id.icon)
                        .font(.headline)
                        .foregroundStyle(unlocked ? .white : StallTheme.inkSecondary)
                        .frame(width: 38, height: 38)
                        .background(
                            unlocked ? StallTheme.accentOrange : StallTheme.surfaceMuted.opacity(0.7),
                            in: RoundedRectangle(cornerRadius: 10)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(id.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(StallTheme.ink)
                        Text(id.detail)
                            .font(.caption)
                            .foregroundStyle(StallTheme.inkSecondary)
                    }

                    Spacer()

                    Text(unlocked ? "달성" : "+\(id.rewardCoins.wonString)")
                        .font(.caption.monospacedDigit().weight(.heavy))
                        .foregroundStyle(unlocked ? StallTheme.accentGreen : StallTheme.accentOrange)
                }
                .padding(12)
                .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                .opacity(unlocked ? 1.0 : 0.85)
            }
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.subheadline.weight(.heavy))
            .foregroundStyle(StallTheme.ink)
    }
}
