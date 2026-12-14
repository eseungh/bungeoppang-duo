import Foundation

public struct TycoonEngine: Sendable {
    public private(set) var coins: Int
    public private(set) var day: Int
    public private(set) var bestDayRevenue: Int
    public private(set) var reputation: Double
    public private(set) var totalServedAllTime: Int
    public private(set) var unlockedFillings: [Filling]
    public private(set) var upgradeLevels: [UpgradeKind: Int]
    public private(set) var currentStage: StallStage
    public private(set) var regularProgress: [String: RegularCustomerProgress]
    public private(set) var unlockedAchievements: [AchievementID]
    public private(set) var hingeFlipCount: Int

    public var selectedFilling: Filling = .redBean
    public private(set) var molds: [MoldSlot] = []
    public private(set) var customers: [CustomerOrder] = []
    public private(set) var rack: [Filling: Int] = [:]
    public let maxRackCapacity: Int = 8

    public private(set) var shiftPhase: ShiftPhase = .idle
    public private(set) var remainingShiftSeconds: Double = GameCatalog.shiftDurationSeconds
    public private(set) var combo: Int = 0
    public private(set) var maxComboToday: Int = 0
    public private(set) var todayRevenue: Int = 0
    public private(set) var todayTips: Int = 0
    public private(set) var todayServed: Int = 0
    public private(set) var todayMissed: Int = 0
    public private(set) var todayBurnt: Int = 0

    public private(set) var lastEvent: GameEvent?
    private var feedbackQueue: [FeedbackCue] = []

    private var spawnCooldown: Double = 2.0
    private var autoFlipTimer: Double = 0.0

    public init(saveData: PersistentSaveData = PersistentSaveData()) {
        self.coins = saveData.coins
        self.day = max(1, saveData.day)
        self.bestDayRevenue = saveData.bestDayRevenue
        self.reputation = min(5.0, max(1.0, saveData.reputation))
        self.totalServedAllTime = saveData.totalServedAllTime
        self.unlockedFillings = saveData.unlockedFillings.isEmpty ? [.redBean] : saveData.unlockedFillings
        self.upgradeLevels = saveData.upgradeLevels
        self.currentStage = saveData.currentStage
        self.regularProgress = saveData.regularProgress
        self.unlockedAchievements = saveData.unlockedAchievements
        self.hingeFlipCount = saveData.hingeFlipCount
        self.selectedFilling = self.unlockedFillings.first ?? .redBean
        rebuildMolds()
    }

    public mutating func drainFeedback() -> [FeedbackCue] {
        let cues = feedbackQueue
        feedbackQueue.removeAll(keepingCapacity: true)
        return cues
    }

    public var totalRackCount: Int {
        rack.values.reduce(0, +)
    }

    public var moldCount: Int {
        GameCatalog.baseMoldCount + upgradeLevel(.extraMold)
    }

    public var heatMultiplier: Double {
        1.0 + Double(upgradeLevel(.heatBooster)) * 0.15
    }

    public var burnGraceBonusSeconds: Double {
        Double(upgradeLevel(.warmKeeper)) * 1.5
    }

    public var hasAutoAssistant: Bool {
        upgradeLevel(.autoAssistant) > 0
    }

    public func upgradeLevel(_ kind: UpgradeKind) -> Int {
        upgradeLevels[kind, default: 0]
    }

    public func price(for filling: Filling) -> Int {
        filling.basePrice + upgradeLevel(.premiumBatter) * 200
    }

    public func isUnlocked(_ filling: Filling) -> Bool {
        unlockedFillings.contains(filling)
    }

    public func isStageUnlocked(_ stage: StallStage) -> Bool {
        totalServedAllTime >= stage.requiredTotalServed
    }

    public func isAchievementUnlocked(_ id: AchievementID) -> Bool {
        unlockedAchievements.contains(id)
    }

    public func sortedRegulars() -> [RegularCustomerProgress] {
        regularProgress.values.sorted {
            if $0.servedCount == $1.servedCount {
                return $0.personaName < $1.personaName
            }
            return $0.servedCount > $1.servedCount
        }
    }

    public mutating func selectStage(_ stage: StallStage) {
        guard isStageUnlocked(stage) else {
            emit("\(stage.title)은(는) 누적 \(stage.requiredTotalServed)마리 판매 시 해금됩니다.", positive: false)
            feedbackQueue.append(.error)
            return
        }
        currentStage = stage
        emit("\(stage.emoji) \(stage.title) 영업지 선택!", positive: true)
        feedbackQueue.append(.upgrade)
    }

    public mutating func selectFilling(_ filling: Filling) {
        guard isUnlocked(filling) else { return }
        selectedFilling = filling
    }

    public mutating func startShift() {
        var rng = SystemRandomNumberGenerator()
        startShift(using: &rng)
    }

    public mutating func startShift(using generator: inout some RandomNumberGenerator) {
        rebuildMolds()
        customers = []
        rack = [:]
        shiftPhase = .open
        remainingShiftSeconds = GameCatalog.shiftDurationSeconds
        combo = 0
        maxComboToday = 0
        todayRevenue = 0
        todayTips = 0
        todayServed = 0
        todayMissed = 0
        todayBurnt = 0
        spawnCooldown = 2.5
        autoFlipTimer = 0.0

        customers.append(makeNextCustomer(using: &generator))
        customers.append(makeNextCustomer(using: &generator))
        emit("\(currentStage.emoji) \(currentStage.title) · DAY \(day) 영업 시작!", positive: true)
    }

    public mutating func returnToIdle() {
        shiftPhase = .idle
        rebuildMolds()
        customers = []
        rack = [:]
    }

    public mutating func advance(by dt: Double) {
        var rng = SystemRandomNumberGenerator()
        advance(by: dt, using: &rng)
    }

    public mutating func advance(by dt: Double, using generator: inout some RandomNumberGenerator) {
        guard dt > 0, case .open = shiftPhase else { return }

        remainingShiftSeconds = max(0, remainingShiftSeconds - dt)
        advanceMolds(by: dt)
        advanceCustomers(by: dt)
        tryAutoAssist(by: dt)
        trySpawnCustomer(by: dt, using: &generator)
        tryAutoDeliverFromRack()

        if remainingShiftSeconds <= 0 {
            finishShift()
        }
    }

    public mutating func tapMold(id: Int) {
        guard case .open = shiftPhase,
              let index = molds.firstIndex(where: { $0.id == id }) else { return }

        switch molds[index].state {
        case .empty:
            molds[index].state = .batterPoured
            feedbackQueue.append(.pour)
        case .batterPoured:
            molds[index].state = .cookingFront(filling: selectedFilling, progress: 0)
            feedbackQueue.append(.fill)
        case .cookingFront:
            break
        case let .readyToFlip(filling, _):
            molds[index].state = .cookingBack(filling: filling, progress: 0)
            emit("\(filling.displayName) 붕어빵 뒤집기 성공!", positive: true)
            feedbackQueue.append(.flip)
        case .cookingBack:
            break
        case let .goldenReady(filling, _):
            if serveDirectlyToBestCustomer(filling: filling) {
                molds[index].state = .empty
            } else if totalRackCount < maxRackCapacity {
                rack[filling, default: 0] += 1
                molds[index].state = .empty
                emit("\(filling.displayName) 붕어빵을 보온대에 올렸어요.", positive: true)
                feedbackQueue.append(.flip)
            } else {
                emit("보온대가 가득 찼어요! 먼저 손님께 전달하세요.", positive: false)
                feedbackQueue.append(.error)
            }
        case let .burnt(filling):
            molds[index].state = .empty
            emit("탄 \(filling.displayName) 붕어빵을 정리했어요.", positive: false)
            feedbackQueue.append(.pour)
        }
    }

    public mutating func pourAllEmptyMolds() {
        guard case .open = shiftPhase else { return }
        var poured = 0
        for idx in molds.indices {
            if case .empty = molds[idx].state {
                molds[idx].state = .batterPoured
                poured += 1
            } else if case .batterPoured = molds[idx].state {
                molds[idx].state = .cookingFront(filling: selectedFilling, progress: 0)
                poured += 1
            }
        }
        if poured > 0 {
            emit("빈 틀 \(poured)칸 일괄 작업 완료!", positive: true)
            feedbackQueue.append(.fill)
        }
    }

    @discardableResult
    public mutating func flipAllReadyMolds(viaHinge: Bool = false) -> Int {
        guard case .open = shiftPhase else { return 0 }
        var flipped = 0
        for idx in molds.indices {
            if case let .readyToFlip(filling, _) = molds[idx].state {
                molds[idx].state = .cookingBack(filling: filling, progress: 0)
                flipped += 1
            }
        }
        if flipped > 0 {
            if viaHinge {
                hingeFlipCount += 1
                emit("폴드 힌지 액션! \(flipped)마리 동시 뒤집기!", positive: true)
                feedbackQueue.append(.hingeFlip)
                evaluateAchievements()
            } else {
                emit("한 번에 \(flipped)마리 뒤집기!", positive: true)
                feedbackQueue.append(.flip)
            }
        }
        return flipped
    }

    public mutating func serveCustomer(id: UUID) {
        guard case .open = shiftPhase,
              let index = customers.firstIndex(where: { $0.id == id }) else { return }
        let filling = customers[index].filling
        guard rack[filling, default: 0] > 0 else {
            emit("\(filling.displayName) 붕어빵이 보온대에 없어요.", positive: false)
            feedbackQueue.append(.error)
            return
        }

        rack[filling, default: 0] -= 1
        if rack[filling] == 0 { rack.removeValue(forKey: filling) }
        applyServe(toCustomerAt: index, filling: filling)
    }

    public mutating func purchaseUpgrade(_ kind: UpgradeKind) -> Bool {
        let level = upgradeLevel(kind)
        guard level < kind.maxLevel else { return false }
        let cost = kind.cost(forCurrentLevel: level)
        guard coins >= cost else {
            emit("코인이 부족합니다 (\(cost)원 필요)", positive: false)
            feedbackQueue.append(.error)
            return false
        }

        coins -= cost
        upgradeLevels[kind] = level + 1
        if kind == .extraMold {
            rebuildMolds()
        }
        emit("\(kind.title) Lv.\(level + 1) 업그레이드 완료!", positive: true)
        feedbackQueue.append(.upgrade)
        evaluateAchievements()
        return true
    }

    public mutating func unlockFilling(_ filling: Filling) -> Bool {
        guard !isUnlocked(filling) else { return false }
        let cost = filling.unlockCost
        guard coins >= cost else {
            emit("코인이 부족합니다 (\(cost)원 필요)", positive: false)
            feedbackQueue.append(.error)
            return false
        }
        coins -= cost
        unlockedFillings.append(filling)
        selectedFilling = filling
        emit("새 메뉴 '\(filling.displayName) 붕어빵' 해금!", positive: true)
        feedbackQueue.append(.upgrade)
        evaluateAchievements()
        return true
    }

    public func exportSaveData() -> PersistentSaveData {
        PersistentSaveData(
            coins: coins,
            day: day,
            bestDayRevenue: bestDayRevenue,
            reputation: reputation,
            totalServedAllTime: totalServedAllTime,
            unlockedFillings: unlockedFillings,
            upgradeLevels: upgradeLevels,
            currentStage: currentStage,
            regularProgress: regularProgress,
            unlockedAchievements: unlockedAchievements,
            hingeFlipCount: hingeFlipCount
        )
    }

    // MARK: - Private Simulation Helpers

    private func makeNextCustomer(using generator: inout some RandomNumberGenerator) -> CustomerOrder {
        GameCatalog.makeCustomer(
            day: day,
            stage: currentStage,
            unlockedFillings: unlockedFillings,
            regularProgress: regularProgress,
            using: &generator
        )
    }

    private mutating func rebuildMolds() {
        let targetCount = moldCount
        if molds.count < targetCount {
            for id in molds.count..<targetCount {
                molds.append(MoldSlot(id: id, state: .empty))
            }
        } else if molds.count > targetCount {
            molds = Array(molds.prefix(targetCount))
        }
        if case .idle = shiftPhase {
            molds = (0..<targetCount).map { MoldSlot(id: $0, state: .empty) }
        }
    }

    private mutating func advanceMolds(by dt: Double) {
        let flipWindow = GameCatalog.baseFlipWindowSeconds + burnGraceBonusSeconds
        let goldenWindow = GameCatalog.baseGoldenWindowSeconds + burnGraceBonusSeconds

        for idx in molds.indices {
            switch molds[idx].state {
            case .empty, .batterPoured, .burnt:
                break
            case let .cookingFront(filling, progress):
                let nextProgress = progress + (dt * heatMultiplier) / filling.cookDurationPerSide
                if nextProgress >= 1.0 {
                    molds[idx].state = .readyToFlip(filling: filling, waitElapsed: 0)
                } else {
                    molds[idx].state = .cookingFront(filling: filling, progress: nextProgress)
                }
            case let .readyToFlip(filling, waitElapsed):
                let nextWait = waitElapsed + dt
                if nextWait >= flipWindow {
                    molds[idx].state = .burnt(filling: filling)
                    registerBurn(filling: filling)
                } else {
                    molds[idx].state = .readyToFlip(filling: filling, waitElapsed: nextWait)
                }
            case let .cookingBack(filling, progress):
                let nextProgress = progress + (dt * heatMultiplier) / filling.cookDurationPerSide
                if nextProgress >= 1.0 {
                    molds[idx].state = .goldenReady(filling: filling, waitElapsed: 0)
                } else {
                    molds[idx].state = .cookingBack(filling: filling, progress: nextProgress)
                }
            case let .goldenReady(filling, waitElapsed):
                let nextWait = waitElapsed + dt
                if nextWait >= goldenWindow {
                    molds[idx].state = .burnt(filling: filling)
                    registerBurn(filling: filling)
                } else {
                    molds[idx].state = .goldenReady(filling: filling, waitElapsed: nextWait)
                }
            }
        }
    }

    private mutating func advanceCustomers(by dt: Double) {
        var expiredIndices: [Int] = []
        for idx in customers.indices {
            customers[idx].remainingPatience -= dt
            if customers[idx].remainingPatience <= 0 {
                expiredIndices.append(idx)
            }
        }
        for idx in expiredIndices.reversed() {
            let lost = customers.remove(at: idx)
            todayMissed += 1
            combo = 0
            reputation = max(1.0, reputation - 0.12)
            emit("\(lost.personaName) 손님이 기다리다 떠났어요...", positive: false)
            feedbackQueue.append(.customerLost)
        }
    }

    private mutating func tryAutoAssist(by dt: Double) {
        guard hasAutoAssistant else { return }
        autoFlipTimer += dt
        guard autoFlipTimer >= 1.2 else { return }
        autoFlipTimer = 0

        if let index = molds.firstIndex(where: { $0.state.isReadyToFlip }),
           case let .readyToFlip(filling, _) = molds[index].state {
            molds[index].state = .cookingBack(filling: filling, progress: 0)
            emit("알바생이 \(filling.displayName) 붕어빵을 뒤집었어요!", positive: true)
            feedbackQueue.append(.flip)
        }
    }

    private mutating func trySpawnCustomer(by dt: Double, using generator: inout some RandomNumberGenerator) {
        spawnCooldown -= dt
        guard spawnCooldown <= 0 else { return }

        if customers.count < GameCatalog.maxQueueSize {
            customers.append(makeNextCustomer(using: &generator))
        }
        let rawInterval = max(4.2, 8.2 - Double(day - 1) * 0.45) / currentStage.spawnSpeedMultiplier
        let baseInterval = max(3.4, rawInterval)
        spawnCooldown = Double.random(in: (baseInterval - 1.0)...(baseInterval + 1.0), using: &generator)
    }

    private mutating func tryAutoDeliverFromRack() {
        for filling in Filling.allCases {
            while rack[filling, default: 0] > 0,
                  let idx = bestCustomerIndex(for: filling) {
                rack[filling, default: 0] -= 1
                if rack[filling] == 0 { rack.removeValue(forKey: filling) }
                applyServe(toCustomerAt: idx, filling: filling)
            }
        }
    }

    private mutating func serveDirectlyToBestCustomer(filling: Filling) -> Bool {
        guard let idx = bestCustomerIndex(for: filling) else { return false }
        applyServe(toCustomerAt: idx, filling: filling)
        return true
    }

    private func bestCustomerIndex(for filling: Filling) -> Int? {
        customers.enumerated()
            .filter { $0.element.filling == filling && !$0.element.isComplete }
            .min(by: { $0.element.remainingPatience < $1.element.remainingPatience })?.offset
    }

    private mutating func applyServe(toCustomerAt index: Int, filling: Filling) {
        let customer = customers[index]
        let base = price(for: filling)
        combo += 1
        maxComboToday = max(maxComboToday, combo)

        let regularProfile = regularProgress[customer.personaName]
        let regularMultiplier = regularProfile?.tipMultiplier ?? 1.0

        let patienceBonus = customer.patienceFraction > 0.55 ? 300.0 : 100.0
        let comboBonus = Double(min(600, max(0, (combo - 1) * 80)))
        let tip = Int(((patienceBonus + comboBonus) * currentStage.tipMultiplier * regularMultiplier).rounded())

        coins += base + tip
        todayRevenue += base
        todayTips += tip
        todayServed += 1
        totalServedAllTime += 1
        reputation = min(5.0, reputation + 0.03)

        customers[index].deliveredCount += 1
        let name = customer.personaName

        if customers[index].isComplete {
            let emoji = customer.personaEmoji
            customers.remove(at: index)
            recordRegularServe(name: name, emoji: emoji)
            emit("\(name) 주문 완료! +\(base + tip)원 (콤보 x\(combo))", positive: true)
        } else {
            emit("\(filling.displayName) 전달 +\(base + tip)원", positive: true)
        }

        if combo > 0 && combo % 5 == 0 {
            feedbackQueue.append(.combo(combo))
        } else {
            feedbackQueue.append(.serve)
        }

        evaluateAchievements()
    }

    private mutating func recordRegularServe(name: String, emoji: String) {
        let existing = regularProgress[name] ?? RegularCustomerProgress(
            personaName: name,
            personaEmoji: emoji,
            favoriteFilling: GameCatalog.favoriteFilling(for: name),
            servedCount: 0
        )
        let oldLevel = existing.heartLevel
        var updated = existing
        updated.servedCount += 1
        regularProgress[name] = updated

        if updated.heartLevel > oldLevel {
            emit("단골 레벨업! \(emoji) \(name) ♥ Lv.\(updated.heartLevel)", positive: true)
        }
    }

    private mutating func evaluateAchievements() {
        let checks: [(AchievementID, Bool)] = [
            (.firstServe, totalServedAllTime >= 1),
            (.combo5, max(combo, maxComboToday) >= 5),
            (.combo10, max(combo, maxComboToday) >= 10),
            (.served25, totalServedAllTime >= 25),
            (.served100, totalServedAllTime >= 100),
            (.allFillings, unlockedFillings.count >= Filling.allCases.count),
            (.firstRegular, regularProgress.values.contains { $0.heartLevel >= 2 }),
            (.fullGrill, moldCount >= 8),
            (.stageHanRiver, isStageUnlocked(.hanRiver)),
            (.hingeFlipMaster, hingeFlipCount >= 1)
        ]

        for (id, met) in checks where met && !unlockedAchievements.contains(id) {
            unlockedAchievements.append(id)
            coins += id.rewardCoins
            emit("🏆 업적 달성: \(id.title) (+\(id.rewardCoins)원)", positive: true)
            feedbackQueue.append(.achievement)
        }
    }

    private mutating func registerBurn(filling: Filling) {
        todayBurnt += 1
        combo = 0
        emit("\(filling.displayName) 붕어빵이 타버렸어요!", positive: false)
        feedbackQueue.append(.burn)
    }

    private mutating func finishShift() {
        let total = todayRevenue + todayTips
        if total > bestDayRevenue {
            bestDayRevenue = total
        }
        let summary = DaySummary(
            day: day,
            revenue: todayRevenue,
            tips: todayTips,
            servedCount: todayServed,
            missedCount: todayMissed,
            burntCount: todayBurnt,
            maxCombo: maxComboToday
        )
        day += 1
        shiftPhase = .daySummary(summary)
        emit("DAY \(summary.day) 마감! 총 \(summary.totalEarned)원 매출", positive: true)
        feedbackQueue.append(.dayEnd)
    }

    private mutating func emit(_ message: String, positive: Bool) {
        lastEvent = GameEvent(message: message, isPositive: positive)
    }
}
