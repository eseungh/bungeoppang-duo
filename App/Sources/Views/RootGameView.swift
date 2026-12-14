import BungeoppangCore
import SwiftUI

struct RootGameView: View {
    @Bindable var viewModel: GameViewModel

    var body: some View {
        ZStack {
            StallTheme.background.ignoresSafeArea()

            switch viewModel.engine.shiftPhase {
            case .idle:
                idleLobbyView
            case .open:
                activeGameView
            case let .daySummary(summary):
                activeGameView
                    .blur(radius: 2)
                    .overlay {
                        DaySummarySheet(
                            summary: summary,
                            bestRevenue: viewModel.engine.bestDayRevenue,
                            onNextDay: { viewModel.startShift() },
                            onOpenShop: { viewModel.returnToIdle() }
                        )
                    }
            }
        }
        .sheet(isPresented: $viewModel.isShopSheetPresented) {
            NavigationStack {
                ShopView(viewModel: viewModel)
                    .navigationTitle("포장마차 상점")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("닫기") {
                                viewModel.isShopSheetPresented = false
                            }
                        }
                    }
            }
        }
        .sheet(isPresented: $viewModel.isProgressionSheetPresented) {
            NavigationStack {
                ProgressionView(viewModel: viewModel)
                    .navigationTitle("도감 · 스테이지 · 설정")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("닫기") {
                                viewModel.isProgressionSheetPresented = false
                            }
                        }
                    }
            }
        }
    }

    // MARK: - Idle Lobby

    private var idleLobbyView: some View {
        FoldAdaptiveWorkspace(
            simulatedPosture: viewModel.simulatedPosture,
            onPostureChange: { viewModel.handlePostureChanged($0) },
            leadingPane: {
                lobbyHeroCard
                    .padding(16)
            },
            trailingPane: {
                ShopView(viewModel: viewModel)
                    .padding(.vertical, 8)
            },
            compactBody: {
                ScrollView {
                    VStack(spacing: 16) {
                        lobbyHeroCard
                        ShopView(viewModel: viewModel)
                    }
                    .padding(16)
                }
            }
        )
    }

    private var lobbyHeroCard: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 12)

            Text("🐟")
                .font(.system(size: 72))
                .padding(20)
                .background(
                    Circle()
                        .fill(StallTheme.batterCream)
                        .shadow(color: StallTheme.crispyAmber.opacity(0.25), radius: 12, y: 6)
                )

            VStack(spacing: 6) {
                Text("붕어빵 듀오")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(StallTheme.ink)
                Text("\(viewModel.engine.currentStage.emoji) \(viewModel.engine.currentStage.title) · iPhone Duo 타이쿤")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(StallTheme.inkSecondary)
            }

            HStack(spacing: 12) {
                statPill(label: "DAY", value: "\(viewModel.engine.day)")
                statPill(label: "보유 코인", value: viewModel.engine.coins.wonString)
                statPill(label: "업적", value: "\(viewModel.engine.unlockedAchievements.count)/\(AchievementID.allCases.count)")
            }

            Button {
                viewModel.isProgressionSheetPresented = true
            } label: {
                Label("스테이지 · 단골 · 업적 · 설정", systemImage: "trophy.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(StallTheme.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(StallTheme.surfaceMuted, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)

            Button {
                viewModel.startShift()
            } label: {
                Label("DAY \(viewModel.engine.day) 영업 시작", systemImage: "flame.fill")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(StallTheme.accentOrange, in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)

            Spacer(minLength: 12)
        }
        .padding(20)
        .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
    }

    // MARK: - Active Shift

    private var activeGameView: some View {
        VStack(spacing: 8) {
            topHUD
                .padding(.horizontal, 14)
                .padding(.top, 8)

            if let event = viewModel.engine.lastEvent {
                Text(event.message)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(event.isPositive ? StallTheme.accentGreen : StallTheme.accentRed)
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(
                        (event.isPositive ? StallTheme.accentGreen : StallTheme.accentRed).opacity(0.1),
                        in: Capsule()
                    )
            }

            FoldAdaptiveWorkspace(
                simulatedPosture: viewModel.simulatedPosture,
                onPostureChange: { viewModel.handlePostureChanged($0) },
                leadingPane: {
                    CustomerQueueView(viewModel: viewModel)
                },
                trailingPane: {
                    GrillBoardView(viewModel: viewModel)
                },
                compactBody: {
                    compactActiveBody
                }
            )
        }
    }

    private var topHUD: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(viewModel.engine.currentStage.emoji) D\(viewModel.engine.day)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(StallTheme.inkSecondary)
                Text(timeString(viewModel.engine.remainingShiftSeconds))
                    .font(.headline.monospacedDigit().weight(.heavy))
                    .foregroundStyle(
                        viewModel.engine.remainingShiftSeconds <= 15
                            ? StallTheme.accentRed
                            : StallTheme.ink
                    )
            }

            Divider().frame(height: 26)

            VStack(alignment: .leading, spacing: 2) {
                Text("보유 코인")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(StallTheme.inkSecondary)
                Text(viewModel.engine.coins.wonString)
                    .font(.headline.monospacedDigit().weight(.heavy))
                    .foregroundStyle(StallTheme.accentOrange)
            }

            Spacer()

            if viewModel.engine.combo > 1 {
                Text("x\(viewModel.engine.combo)")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(StallTheme.accentOrange, in: Capsule())
            }

            Button {
                viewModel.isSoundEnabled.toggle()
            } label: {
                Image(systemName: viewModel.isSoundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(StallTheme.ink)
                    .padding(8)
                    .background(StallTheme.surfaceMuted, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("소리 켜기/끄기")

            Button {
                viewModel.isProgressionSheetPresented = true
            } label: {
                Image(systemName: "trophy.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(StallTheme.ink)
                    .padding(8)
                    .background(StallTheme.surfaceMuted, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("도감 및 업적 열기")

            Button {
                viewModel.isShopSheetPresented = true
            } label: {
                Image(systemName: "storefront.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(StallTheme.ink)
                    .padding(8)
                    .background(StallTheme.surfaceMuted, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("상점 열기")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(StallTheme.surface, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
    }

    private var compactActiveBody: some View {
        VStack(spacing: 8) {
            // Compact order ticker so players always see what to bake on the outer 5.4" display.
            if !viewModel.engine.customers.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.engine.customers) { order in
                            HStack(spacing: 4) {
                                Text(order.personaEmoji)
                                Text(order.filling.shortLabel)
                                    .font(.caption.weight(.bold))
                                Text("×\(order.remainingCount)")
                                    .font(.caption.monospacedDigit().weight(.heavy))
                                    .foregroundStyle(StallTheme.accentOrange)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(StallTheme.surface, in: Capsule())
                            .overlay(
                                Capsule().stroke(
                                    order.patienceFraction < 0.3
                                        ? StallTheme.accentRed
                                        : StallTheme.surfaceMuted,
                                    lineWidth: 1.5
                                )
                            )
                        }
                    }
                    .padding(.horizontal, 14)
                }
            }

            Picker("화면 선택", selection: $viewModel.compactTab) {
                ForEach(GameViewModel.CompactTab.allCases) { tab in
                    Label(tab.rawValue, systemImage: tab.icon).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 14)

            Group {
                switch viewModel.compactTab {
                case .grill:
                    GrillBoardView(viewModel: viewModel)
                case .customers:
                    CustomerQueueView(viewModel: viewModel)
                case .shop:
                    ShopView(viewModel: viewModel)
                }
            }
        }
    }

    private func statPill(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(StallTheme.inkSecondary)
            Text(value)
                .font(.subheadline.monospacedDigit().weight(.heavy))
                .foregroundStyle(StallTheme.ink)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(StallTheme.surfaceMuted.opacity(0.6), in: RoundedRectangle(cornerRadius: 12))
    }

    private func timeString(_ seconds: Double) -> String {
        let total = max(0, Int(ceil(seconds)))
        let min = total / 60
        let sec = total % 60
        return String(format: "%d:%02d", min, sec)
    }
}
