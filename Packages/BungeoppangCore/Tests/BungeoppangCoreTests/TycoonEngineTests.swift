import XCTest
@testable import BungeoppangCore

private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}

final class TycoonEngineTests: XCTestCase {
    func testFullCookFlipServeLifecycle() {
        var rng = SeededGenerator(seed: 42)
        var engine = TycoonEngine(saveData: PersistentSaveData(coins: 0, day: 1))
        engine.startShift(using: &rng)

        XCTAssertEqual(engine.molds.count, 4)
        XCTAssertEqual(engine.customers.count, 2)

        // Tap mold 0: empty -> batterPoured -> cookingFront(redBean)
        engine.tapMold(id: 0)
        XCTAssertEqual(engine.molds[0].state, .batterPoured)

        engine.tapMold(id: 0)
        if case .cookingFront(let filling, _) = engine.molds[0].state {
            XCTAssertEqual(filling, .redBean)
        } else {
            XCTFail("Expected cookingFront state")
        }

        // Advance past front cook duration
        engine.advance(by: 3.5, using: &rng)
        XCTAssertTrue(engine.molds[0].state.isReadyToFlip)

        // Flip
        engine.tapMold(id: 0)
        if case .cookingBack = engine.molds[0].state {
            // OK
        } else {
            XCTFail("Expected cookingBack state")
        }

        // Finish baking back side
        engine.advance(by: 3.5, using: &rng)
        XCTAssertTrue(engine.molds[0].state.isReadyToServe)

        // Serve (either directly to matching customer or placed onto rack)
        engine.tapMold(id: 0)
        XCTAssertTrue(engine.molds[0].state.isEmpty)
        XCTAssertTrue(engine.todayServed > 0 || engine.totalRackCount == 1)
    }

    func testUpgradeExpandsMoldsAndIncreasesSpeed() {
        var engine = TycoonEngine(saveData: PersistentSaveData(coins: 20_000, day: 1))
        let boughtMold = engine.purchaseUpgrade(.extraMold)
        XCTAssertTrue(boughtMold)
        XCTAssertEqual(engine.moldCount, 5)
        XCTAssertEqual(engine.molds.count, 5)

        let boughtHeat = engine.purchaseUpgrade(.heatBooster)
        XCTAssertTrue(boughtHeat)
        XCTAssertGreaterThan(engine.heatMultiplier, 1.0)
    }

    func testUnlockFillingAndSelect() {
        var engine = TycoonEngine(saveData: PersistentSaveData(coins: 10_000, day: 1))
        XCTAssertFalse(engine.isUnlocked(.custard))

        let unlocked = engine.unlockFilling(.custard)
        XCTAssertTrue(unlocked)
        XCTAssertTrue(engine.isUnlocked(.custard))
        XCTAssertEqual(engine.selectedFilling, .custard)
    }

    func testShiftEndsWithSummaryAndIncrementsDay() {
        var rng = SeededGenerator(seed: 7)
        var engine = TycoonEngine(saveData: PersistentSaveData(coins: 1_000, day: 1))
        engine.startShift(using: &rng)

        engine.advance(by: 91.0, using: &rng)
        if case .daySummary(let summary) = engine.shiftPhase {
            XCTAssertEqual(summary.day, 1)
            XCTAssertEqual(engine.day, 2)
        } else {
            XCTFail("Expected daySummary phase after shift duration elapses")
        }
    }

    func testAutoAssistantFlipsReadyMold() {
        var rng = SeededGenerator(seed: 99)
        var engine = TycoonEngine(
            saveData: PersistentSaveData(
                coins: 0,
                day: 1,
                upgradeLevels: [.autoAssistant: 1]
            )
        )
        engine.startShift(using: &rng)
        engine.tapMold(id: 0)
        engine.tapMold(id: 0)

        // Advance up to just before front finishes (autoFlipTimer resets at 3.0s while nothing is ready)
        engine.advance(by: 3.0, using: &rng)
        // Finish front cooking (autoFlipTimer is now 0.4s < 1.2s)
        engine.advance(by: 0.4, using: &rng)
        XCTAssertTrue(engine.molds[0].state.isReadyToFlip)

        // Assistant reacts once 1.2s total elapses (0.4 + 1.0 = 1.4s >= 1.2s)
        engine.advance(by: 1.0, using: &rng)
        if case .cookingBack = engine.molds[0].state {
            // OK
        } else {
            XCTFail("Expected auto-assistant to flip ready mold")
        }
    }

    func testHingeFlipUnlocksAchievementAndEmitsFeedback() {
        var rng = SeededGenerator(seed: 123)
        var engine = TycoonEngine(saveData: PersistentSaveData(coins: 0, day: 1))
        engine.startShift(using: &rng)

        engine.tapMold(id: 0)
        engine.tapMold(id: 0)
        engine.advance(by: 3.5, using: &rng)

        let flipped = engine.flipAllReadyMolds(viaHinge: true)
        XCTAssertEqual(flipped, 1)
        XCTAssertEqual(engine.hingeFlipCount, 1)
        XCTAssertTrue(engine.isAchievementUnlocked(.hingeFlipMaster))

        let cues = engine.drainFeedback()
        XCTAssertTrue(cues.contains(.hingeFlip))
        XCTAssertTrue(cues.contains(.achievement))
    }

    func testStageUnlockDependsOnTotalServed() {
        var engine = TycoonEngine(saveData: PersistentSaveData(coins: 0, day: 1, totalServedAllTime: 10))
        XCTAssertFalse(engine.isStageUnlocked(.university))

        engine = TycoonEngine(saveData: PersistentSaveData(coins: 0, day: 2, totalServedAllTime: 20))
        XCTAssertTrue(engine.isStageUnlocked(.university))
        engine.selectStage(.university)
        XCTAssertEqual(engine.currentStage, .university)
    }

    func testLegacySaveDecodingDefaultsNewFields() throws {
        let legacyJSON = """
        {
          "coins": 5000,
          "day": 3,
          "bestDayRevenue": 9000,
          "reputation": 4.2,
          "totalServedAllTime": 18,
          "unlockedFillings": ["redBean", "custard"],
          "upgradeLevels": {"extraMold": 1}
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(PersistentSaveData.self, from: legacyJSON)
        XCTAssertEqual(decoded.coins, 5000)
        XCTAssertEqual(decoded.currentStage, .neighborhood)
        XCTAssertTrue(decoded.unlockedAchievements.isEmpty)
        XCTAssertEqual(decoded.hingeFlipCount, 0)
    }
}
