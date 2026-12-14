import Foundation

public struct CustomerPersona: Sendable {
    public let name: String
    public let emoji: String
    public let patienceRange: ClosedRange<Double>
    public let countRange: ClosedRange<Int>

    public init(name: String, emoji: String, patienceRange: ClosedRange<Double>, countRange: ClosedRange<Int>) {
        self.name = name
        self.emoji = emoji
        self.patienceRange = patienceRange
        self.countRange = countRange
    }
}

public enum GameCatalog {
    public static let shiftDurationSeconds: Double = 90.0
    public static let baseMoldCount: Int = 4
    public static let maxQueueSize: Int = 5
    public static let baseFlipWindowSeconds: Double = 6.5
    public static let baseGoldenWindowSeconds: Double = 7.5

    public static let personas: [CustomerPersona] = [
        CustomerPersona(name: "하교길 학생", emoji: "🧑‍🎓", patienceRange: 26...34, countRange: 1...2),
        CustomerPersona(name: "퇴근 직장인", emoji: "👩‍💼", patienceRange: 22...30, countRange: 2...3),
        CustomerPersona(name: "동네 할머니", emoji: "👵", patienceRange: 30...40, countRange: 2...4),
        CustomerPersona(name: "산책 커플", emoji: "🧣", patienceRange: 24...32, countRange: 2...3),
        CustomerPersona(name: "겨울 러너", emoji: "🏃", patienceRange: 19...26, countRange: 1...2),
        CustomerPersona(name: "야근 개발자", emoji: "👨‍💻", patienceRange: 23...31, countRange: 2...4)
    ]

    public static func favoriteFilling(for personaName: String) -> Filling {
        switch personaName {
        case "하교길 학생": return .custard
        case "퇴근 직장인": return .redBean
        case "동네 할머니": return .redBean
        case "산책 커플": return .pizza
        case "겨울 러너": return .sweetPotato
        case "야근 개발자": return .pizza
        default: return .redBean
        }
    }

    public static func makeCustomer(
        day: Int,
        stage: StallStage = .neighborhood,
        unlockedFillings: [Filling],
        regularProgress: [String: RegularCustomerProgress] = [:],
        using generator: inout some RandomNumberGenerator
    ) -> CustomerOrder {
        let persona = personas.randomElement(using: &generator) ?? personas[0]
        let progress = regularProgress[persona.name]
        let heartLevel = progress?.heartLevel ?? 1
        let isRegular = progress?.isVIP ?? false

        let fav = favoriteFilling(for: persona.name)
        let filling: Filling
        if isRegular, unlockedFillings.contains(fav), Double.random(in: 0...1, using: &generator) < 0.65 {
            filling = fav
        } else {
            filling = unlockedFillings.randomElement(using: &generator) ?? .redBean
        }

        let daySpeedBonus = min(6.0, Double(day - 1) * 0.6)
        let rawPatience = Double.random(in: persona.patienceRange, using: &generator)
        let regularPatienceBonus = Double(heartLevel - 1) * 1.5
        let patience = max(14.0, rawPatience - daySpeedBonus + regularPatienceBonus)

        let maxCountBoost = (day >= 3 ? 1 : 0) + stage.extraOrderCountBonus
        let count = Int.random(
            in: persona.countRange.lowerBound...(persona.countRange.upperBound + maxCountBoost),
            using: &generator
        )

        return CustomerOrder(
            personaName: persona.name,
            personaEmoji: persona.emoji,
            filling: filling,
            requestedCount: count,
            maxPatience: patience,
            isRegular: isRegular,
            regularHeartLevel: heartLevel
        )
    }
}
