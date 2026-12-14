import BungeoppangCore
import Foundation
import Observation

@MainActor
@Observable
final class GameViewModel {
    private(set) var engine: TycoonEngine
    var compactTab: CompactTab = .grill
    var isShopSheetPresented: Bool = false

    private var timer: Timer?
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
        if let data = UserDefaults.standard.data(forKey: "bungeoppang_duo_save_v1"),
           let decoded = try? JSONDecoder().decode(PersistentSaveData.self, from: data) {
            self.engine = TycoonEngine(saveData: decoded)
        } else {
            self.engine = TycoonEngine()
        }
    }

    func startShift() {
        engine.startShift()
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
    }

    func selectFilling(_ filling: Filling) {
        engine.selectFilling(filling)
    }

    func pourAllEmptyMolds() {
        engine.pourAllEmptyMolds()
    }

    func flipAllReadyMolds() {
        engine.flipAllReadyMolds()
    }

    func serveCustomer(id: UUID) {
        engine.serveCustomer(id: id)
    }

    func purchaseUpgrade(_ kind: UpgradeKind) {
        if engine.purchaseUpgrade(kind) {
            save()
        }
    }

    func unlockFilling(_ filling: Filling) {
        if engine.unlockFilling(filling) {
            save()
        }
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

                if wasOpen, case .daySummary = self.engine.shiftPhase {
                    self.stopLoop()
                    self.save()
                }
            }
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
