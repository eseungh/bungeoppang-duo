import Foundation

public enum StallStage: String, CaseIterable, Codable, Identifiable, Sendable {
    case neighborhood
    case university
    case nightMarket
    case hanRiver

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .neighborhood: return "동네 골목"
        case .university: return "대학가 앞"
        case .nightMarket: return "겨울 야시장"
        case .hanRiver: return "한강공원"
        }
    }

    public var emoji: String {
        switch self {
        case .neighborhood: return "🏘️"
        case .university: return "🎓"
        case .nightMarket: return "🏮"
        case .hanRiver: return "🌉"
        }
    }

    public var subtitle: String {
        switch self {
        case .neighborhood: return "따뜻한 시작 · 기본 손님 유입"
        case .university: return "팁 +15% · 학생 주문량 증가"
        case .nightMarket: return "팁 +30% · 단골 등장 확률 상승"
        case .hanRiver: return "팁 +50% · 러시 타임 최고 매출"
        }
    }

    public var requiredTotalServed: Int {
        switch self {
        case .neighborhood: return 0
        case .university: return 15
        case .nightMarket: return 45
        case .hanRiver: return 90
        }
    }

    public var tipMultiplier: Double {
        switch self {
        case .neighborhood: return 1.0
        case .university: return 1.15
        case .nightMarket: return 1.30
        case .hanRiver: return 1.50
        }
    }

    public var spawnSpeedMultiplier: Double {
        switch self {
        case .neighborhood: return 1.0
        case .university: return 1.12
        case .nightMarket: return 1.24
        case .hanRiver: return 1.35
        }
    }

    public var extraOrderCountBonus: Int {
        switch self {
        case .neighborhood: return 0
        case .university, .nightMarket: return 1
        case .hanRiver: return 1
        }
    }
}

public struct RegularCustomerProgress: Codable, Equatable, Sendable {
    public let personaName: String
    public let personaEmoji: String
    public let favoriteFilling: Filling
    public var servedCount: Int

    public init(
        personaName: String,
        personaEmoji: String,
        favoriteFilling: Filling,
        servedCount: Int = 0
    ) {
        self.personaName = personaName
        self.personaEmoji = personaEmoji
        self.favoriteFilling = favoriteFilling
        self.servedCount = servedCount
    }

    /// 0 -> 1(초면), 3 -> 2(단골), 6 -> 3(찐단골), 10 -> 4(VIP), 15+ -> 5(전설의 단골)
    public var heartLevel: Int {
        switch servedCount {
        case 0..<3: return 1
        case 3..<6: return 2
        case 6..<10: return 3
        case 10..<15: return 4
        default: return 5
        }
    }

    public var tipMultiplier: Double {
        1.0 + Double(heartLevel - 1) * 0.15
    }

    public var isVIP: Bool {
        heartLevel >= 2
    }
}

public enum AchievementID: String, CaseIterable, Codable, Identifiable, Sendable {
    case firstServe
    case combo5
    case combo10
    case served25
    case served100
    case allFillings
    case firstRegular
    case fullGrill
    case stageHanRiver
    case hingeFlipMaster

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .firstServe: return "첫 붕어빵"
        case .combo5: return "불붙은 손놀림"
        case .combo10: return "달인의 뒤집기"
        case .served25: return "동네 인기 맛집"
        case .served100: return "전설의 붕어빵집"
        case .allFillings: return "메뉴 마스터"
        case .firstRegular: return "단골 확보"
        case .fullGrill: return "풀옵션 철판"
        case .stageHanRiver: return "한강 진출"
        case .hingeFlipMaster: return "폴드 달인"
        }
    }

    public var detail: String {
        switch self {
        case .firstServe: return "붕어빵 1마리 판매하기"
        case .combo5: return "5콤보 달성하기"
        case .combo10: return "10콤보 달성하기"
        case .served25: return "누적 25마리 판매하기"
        case .served100: return "누적 100마리 판매하기"
        case .allFillings: return "4종 메뉴 모두 해금하기"
        case .firstRegular: return "단골 하트 Lv.2 이상 달성하기"
        case .fullGrill: return "붕어빵 틀 8칸으로 확장하기"
        case .stageHanRiver: return "한강공원 스테이지 해금하기"
        case .hingeFlipMaster: return "힌지/폴드 제스처로 뒤집기"
        }
    }

    public var icon: String {
        switch self {
        case .firstServe: return "fish.fill"
        case .combo5: return "bolt.fill"
        case .combo10: return "flame.fill"
        case .served25: return "star.fill"
        case .served100: return "crown.fill"
        case .allFillings: return "fork.knife.circle.fill"
        case .firstRegular: return "heart.fill"
        case .fullGrill: return "square.grid.3x3.fill"
        case .stageHanRiver: return "map.fill"
        case .hingeFlipMaster: return "rectangle.split.2x1.fill"
        }
    }

    public var rewardCoins: Int {
        switch self {
        case .firstServe: return 2000
        case .combo5: return 3000
        case .combo10: return 7000
        case .served25: return 5000
        case .served100: return 15000
        case .allFillings: return 10000
        case .firstRegular: return 4000
        case .fullGrill: return 12000
        case .stageHanRiver: return 20000
        case .hingeFlipMaster: return 3000
        }
    }
}

public enum FeedbackCue: Equatable, Sendable {
    case pour
    case fill
    case flip
    case hingeFlip
    case serve
    case combo(Int)
    case burn
    case customerLost
    case upgrade
    case achievement
    case dayEnd
    case error
}
