import BungeoppangCore
import Foundation
import Observation

@MainActor
@Observable
final class GameViewModel {
    private(set) var engine: TycoonEngine = TycoonEngine()
    var compactTab: CompactTab = .grill
    var isShopSheetPresented: Bool = false
    var isProgressionSheetPresented: Bool = false
    var currentPosture: FoldPosture = .closed
    var simulatedPosture: FoldPosture? = nil

    @ObservationIgnored
    let feedback = FeedbackManager()

    var isSoundEnabled: Bool = true {
        didSet { feedback.isSoundEnabled = isSoundEnabled }
    }

    var isHapticsEnabled: Bool = true {
        didSet { feedback.isHapticsEnabled = isHapticsEnabled }
    }

    @ObservationIgnored
    private var timer: Timer?
    @ObservationIgnored
    private let saveKey = "bungeoppang_duo_save_v1"

    enum CompactTab: String, CaseIterable, Identifiable {
        case grill = "틀"
        case customers = "손님"
        case shop = "상점"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .grill: return "flame.fill"
            case .customers: return "person.2.fill"
            case .shop: return "storefront.fill"
            }
        }
    }

    init() {
        let savedSound = feedback.isSoundEnabled
        let savedHaptics = feedback.isHapticsEnabled
        self.isSoundEnabled = savedSound
        self.isHapticsEnabled = savedHaptics

        if let data = UserDefaults.standard.data(forKey: "bungeoppang_duo_save_v1"),
           let decoded = try? JSONDecoder().decode(PersistentSaveData.self, from: data) {
            self.engine = TycoonEngine(saveData: decoded)
        }
    }

    func startShift() {
        engine.startShift()
        flushFeedback()
        compactTab = .grill
        startLoop()
    }

    func returnToIdle() {
        stopLoop()
        engine.returnToIdle()
        save()
    }

    func tapMold(id: Int) {
        engine.tapMold(id: id)
        flushFeedback()
    }

    func selectFilling(_ filling: Filling) {
        engine.selectFilling(filling)
    }

    func selectStage(_ stage: StallStage) {
        engine.selectStage(stage)
        flushFeedback()
        save()
    }

    func pourAllEmptyMolds() {
        engine.pourAllEmptyMolds()
        flushFeedback()
    }

    func flipAllReadyMolds() {
        _ = engine.flipAllReadyMolds(viaHinge: false)
        flushFeedback()
    }

    /// 힌지/폴드 액션으로 익은 붕어빵을 한 번에 뒤집습니다.
    func triggerHingeFlip() {
        let flipped = engine.flipAllReadyMolds(viaHinge: true)
        if flipped == 0 {
            feedback.play(.pour)
        } else {
            flushFeedback()
            save()
        }
    }

    /// 실제 기기 힌지가 없을 때(또는 시뮬레이터) 접힘/반접힘/펼침 포즈를 순환 테스트합니다.
    func cycleSimulatedPosture() {
        switch currentPosture {
        case .closed:
            simulatedPosture = .halfFolded
        case .halfFolded:
            simulatedPosture = .flat
        case .flat:
            simulatedPosture = nil
        }
        feedback.play(.flip)
    }

    func handlePostureChanged(_ newPosture: FoldPosture) {
        let previous = currentPosture
        currentPosture = newPosture

        // 반접힘에서 펼침으로 열면 "붕어빵 철판 뚜껑 열기 + 뒤집기" 인터랙션 발동!
        if previous == .halfFolded && newPosture == .flat {
            triggerHingeFlip()
        }
    }

    func serveCustomer(id: UUID) {
        engine.serveCustomer(id: id)
        flushFeedback()
    }

    func purchaseUpgrade(_ kind: UpgradeKind) {
        if engine.purchaseUpgrade(kind) {
            save()
        }
        flushFeedback()
    }

    func unlockFilling(_ filling: Filling) {
        if engine.unlockFilling(filling) {
            save()
        }
        flushFeedback()
    }

    func resetAllProgress() {
        stopLoop()
        UserDefaults.standard.removeObject(forKey: saveKey)
        engine = TycoonEngine()
    }

    private func startLoop() {
        stopLoop()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let wasOpen: Bool
                if case .open = self.engine.shiftPhase {
                    wasOpen = true
                } else {
                    wasOpen = false
                }

                self.engine.advance(by: 0.1)
                self.flushFeedback()

                if wasOpen, case .daySummary = self.engine.shiftPhase {
                    self.stopLoop()
                    self.save()
                }
            }
        }
    }

    private func flushFeedback() {
        for cue in engine.drainFeedback() {
            feedback.play(cue)
        }
    }

    private func stopLoop() {
        timer?.invalidate()
        timer = nil
    }

    private func save() {
        let data = engine.exportSaveData()
        if let encoded = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
}
