import Foundation

public enum Filling: String, CaseIterable, Codable, Identifiable, Sendable {
    case redBean
    case custard
    case pizza
    case sweetPotato

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .redBean: return "팥"
        case .custard: return "슈크림"
        case .pizza: return "피자"
        case .sweetPotato: return "고구마"
        }
    }

    public var shortLabel: String {
        switch self {
        case .redBean: return "팥"
        case .custard: return "슈"
        case .pizza: return "피"
        case .sweetPotato: return "고"
        }
    }

    public var emoji: String {
        switch self {
        case .redBean: return "🫘"
        case .custard: return "🍮"
        case .pizza: return "🍕"
        case .sweetPotato: return "🍠"
        }
    }

    public var basePrice: Int {
        switch self {
        case .redBean: return 1000
        case .custard: return 1200
        case .pizza: return 1600
        case .sweetPotato: return 1500
        }
    }

    public var unlockCost: Int {
        switch self {
        case .redBean: return 0
        case .custard: return 8000
        case .pizza: return 18000
        case .sweetPotato: return 28000
        }
    }

    public var cookDurationPerSide: Double {
        switch self {
        case .redBean: return 3.2
        case .custard: return 3.5
        case .pizza: return 4.2
        case .sweetPotato: return 3.9
        }
    }
}

public enum MoldState: Equatable, Codable, Sendable {
    case empty
    case batterPoured
    case cookingFront(filling: Filling, progress: Double)
    case readyToFlip(filling: Filling, waitElapsed: Double)
    case cookingBack(filling: Filling, progress: Double)
    case goldenReady(filling: Filling, waitElapsed: Double)
    case burnt(filling: Filling)

    public var filling: Filling? {
        switch self {
        case .empty, .batterPoured:
            return nil
        case let .cookingFront(filling, _),
             let .readyToFlip(filling, _),
             let .cookingBack(filling, _),
             let .goldenReady(filling, _),
             let .burnt(filling):
            return filling
        }
    }

    public var isEmpty: Bool {
        if case .empty = self { return true }
        return false
    }

    public var isReadyToServe: Bool {
        if case .goldenReady = self { return true }
        return false
    }

    public var isReadyToFlip: Bool {
        if case .readyToFlip = self { return true }
        return false
    }

    public var isBurnt: Bool {
        if case .burnt = self { return true }
        return false
    }
}

public struct MoldSlot: Identifiable, Equatable, Codable, Sendable {
    public let id: Int
    public var state: MoldState

    public init(id: Int, state: MoldState = .empty) {
        self.id = id
        self.state = state
    }
}

public struct CustomerOrder: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let personaName: String
    public let personaEmoji: String
    public let filling: Filling
    public let requestedCount: Int
    public var deliveredCount: Int
    public let maxPatience: Double
    public var remainingPatience: Double
    public let isRegular: Bool
    public let regularHeartLevel: Int

    public init(
        id: UUID = UUID(),
        personaName: String,
        personaEmoji: String,
        filling: Filling,
        requestedCount: Int,
        deliveredCount: Int = 0,
        maxPatience: Double,
        remainingPatience: Double? = nil,
        isRegular: Bool = false,
        regularHeartLevel: Int = 1
    ) {
        self.id = id
        self.personaName = personaName
        self.personaEmoji = personaEmoji
        self.filling = filling
        self.requestedCount = requestedCount
        self.deliveredCount = deliveredCount
        self.maxPatience = maxPatience
        self.remainingPatience = remainingPatience ?? maxPatience
        self.isRegular = isRegular
        self.regularHeartLevel = regularHeartLevel
    }

    public var remainingCount: Int {
        max(0, requestedCount - deliveredCount)
    }

    public var isComplete: Bool {
        deliveredCount >= requestedCount
    }

    public var patienceFraction: Double {
        guard maxPatience > 0 else { return 0 }
        return max(0, min(1, remainingPatience / maxPatience))
    }
}

public enum UpgradeKind: String, CaseIterable, Codable, CodingKeyRepresentable, Identifiable, Sendable {
    case extraMold
    case heatBooster
    case premiumBatter
    case warmKeeper
    case autoAssistant

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .extraMold: return "붕어빵 틀 확장"
        case .heatBooster: return "화력 강화"
        case .premiumBatter: return "황금 반죽"
        case .warmKeeper: return "보온기 업그레이드"
        case .autoAssistant: return "알바생 고용"
        }
    }

    public var subtitle: String {
        switch self {
        case .extraMold: return "틀 1칸 추가 (최대 8칸)"
        case .heatBooster: return "굽는 속도 +15%"
        case .premiumBatter: return "개당 판매가 +200원"
        case .warmKeeper: return "타기 전 여유 시간 +1.5초"
        case .autoAssistant: return "익은 붕어빵 자동 뒤집기"
        }
    }

    public var icon: String {
        switch self {
        case .extraMold: return "square.grid.2x2.fill"
        case .heatBooster: return "flame.fill"
        case .premiumBatter: return "sparkles"
        case .warmKeeper: return "thermometer.sun.fill"
        case .autoAssistant: return "person.crop.circle.badge.checkmark"
        }
    }

    public var maxLevel: Int {
        switch self {
        case .extraMold: return 4 // 4 base + 4 = 8 molds
        case .heatBooster: return 5
        case .premiumBatter: return 6
        case .warmKeeper: return 4
        case .autoAssistant: return 1
        }
    }

    public var baseCost: Int {
        switch self {
        case .extraMold: return 6000
        case .heatBooster: return 4500
        case .premiumBatter: return 5000
        case .warmKeeper: return 4000
        case .autoAssistant: return 15000
        }
    }

    public func cost(forCurrentLevel level: Int) -> Int {
        let multiplier = pow(1.65, Double(level))
        return Int((Double(baseCost) * multiplier / 100.0).rounded()) * 100
    }
}

public enum ShiftPhase: Equatable, Sendable {
    case idle
    case open
    case daySummary(DaySummary)
}

public struct DaySummary: Equatable, Sendable {
    public let day: Int
    public let revenue: Int
    public let tips: Int
    public let servedCount: Int
    public let missedCount: Int
    public let burntCount: Int
    public let maxCombo: Int

    public var totalEarned: Int { revenue + tips }

    public init(
        day: Int,
        revenue: Int,
        tips: Int,
        servedCount: Int,
        missedCount: Int,
        burntCount: Int,
        maxCombo: Int
    ) {
        self.day = day
        self.revenue = revenue
        self.tips = tips
        self.servedCount = servedCount
        self.missedCount = missedCount
        self.burntCount = burntCount
        self.maxCombo = maxCombo
    }
}

public struct GameEvent: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let message: String
    public let isPositive: Bool

    public init(id: UUID = UUID(), message: String, isPositive: Bool = true) {
        self.id = id
        self.message = message
        self.isPositive = isPositive
    }
}

public struct PersistentSaveData: Codable, Equatable, Sendable {
    public var coins: Int
    public var day: Int
    public var bestDayRevenue: Int
    public var reputation: Double
    public var totalServedAllTime: Int
    public var unlockedFillings: [Filling]
    public var upgradeLevels: [UpgradeKind: Int]
    public var currentStage: StallStage
    public var regularProgress: [String: RegularCustomerProgress]
    public var unlockedAchievements: [AchievementID]
    public var hingeFlipCount: Int

    public init(
        coins: Int = 3000,
        day: Int = 1,
        bestDayRevenue: Int = 0,
        reputation: Double = 3.0,
        totalServedAllTime: Int = 0,
        unlockedFillings: [Filling] = [.redBean],
        upgradeLevels: [UpgradeKind: Int] = [:],
        currentStage: StallStage = .neighborhood,
        regularProgress: [String: RegularCustomerProgress] = [:],
        unlockedAchievements: [AchievementID] = [],
        hingeFlipCount: Int = 0
    ) {
        self.coins = coins
        self.day = day
        self.bestDayRevenue = bestDayRevenue
        self.reputation = reputation
        self.totalServedAllTime = totalServedAllTime
        self.unlockedFillings = unlockedFillings
        self.upgradeLevels = upgradeLevels
        self.currentStage = currentStage
        self.regularProgress = regularProgress
        self.unlockedAchievements = unlockedAchievements
        self.hingeFlipCount = hingeFlipCount
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.coins = try container.decodeIfPresent(Int.self, forKey: .coins) ?? 3000
        self.day = try container.decodeIfPresent(Int.self, forKey: .day) ?? 1
        self.bestDayRevenue = try container.decodeIfPresent(Int.self, forKey: .bestDayRevenue) ?? 0
        self.reputation = try container.decodeIfPresent(Double.self, forKey: .reputation) ?? 3.0
        self.totalServedAllTime = try container.decodeIfPresent(Int.self, forKey: .totalServedAllTime) ?? 0
        self.unlockedFillings = try container.decodeIfPresent([Filling].self, forKey: .unlockedFillings) ?? [.redBean]
        self.upgradeLevels = try container.decodeIfPresent([UpgradeKind: Int].self, forKey: .upgradeLevels) ?? [:]
        self.currentStage = try container.decodeIfPresent(StallStage.self, forKey: .currentStage) ?? .neighborhood
        self.regularProgress = try container.decodeIfPresent([String: RegularCustomerProgress].self, forKey: .regularProgress) ?? [:]
        self.unlockedAchievements = try container.decodeIfPresent([AchievementID].self, forKey: .unlockedAchievements) ?? []
        self.hingeFlipCount = try container.decodeIfPresent(Int.self, forKey: .hingeFlipCount) ?? 0
    }
}
