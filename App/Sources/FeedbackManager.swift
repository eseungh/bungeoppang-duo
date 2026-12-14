import AudioToolbox
import BungeoppangCore
import Foundation
import UIKit

@MainActor
final class FeedbackManager {
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let notification = UINotificationFeedbackGenerator()

    private let soundKey = "bungeoppang_sound_enabled"
    private let hapticsKey = "bungeoppang_haptics_enabled"

    var isSoundEnabled: Bool {
        didSet { UserDefaults.standard.set(isSoundEnabled, forKey: soundKey) }
    }

    var isHapticsEnabled: Bool {
        didSet { UserDefaults.standard.set(isHapticsEnabled, forKey: hapticsKey) }
    }

    init() {
        self.isSoundEnabled = UserDefaults.standard.object(forKey: "bungeoppang_sound_enabled") as? Bool ?? true
        self.isHapticsEnabled = UserDefaults.standard.object(forKey: "bungeoppang_haptics_enabled") as? Bool ?? true
        prepare()
    }

    func prepare() {
        lightImpact.prepare()
        mediumImpact.prepare()
        rigidImpact.prepare()
        notification.prepare()
    }

    func play(_ cue: FeedbackCue) {
        switch cue {
        case .pour:
            fireHaptic { lightImpact.impactOccurred(intensity: 0.7) }
            fireSound(1104) // soft tap
        case .fill:
            fireHaptic { lightImpact.impactOccurred(intensity: 0.9) }
            fireSound(1105) // gentle plop
        case .flip:
            fireHaptic { mediumImpact.impactOccurred(intensity: 0.9) }
            fireSound(1106) // crisp click
        case .hingeFlip:
            fireHaptic {
                rigidImpact.impactOccurred(intensity: 1.0)
                mediumImpact.impactOccurred(intensity: 0.85)
            }
            fireSound(1054) // distinct lid-flip chime
        case .serve:
            fireHaptic { notification.notificationOccurred(.success) }
            fireSound(1057) // warm ding
        case .combo:
            fireHaptic {
                mediumImpact.impactOccurred(intensity: 1.0)
                notification.notificationOccurred(.success)
            }
            fireSound(1025) // celebratory chord
        case .burn:
            fireHaptic { notification.notificationOccurred(.error) }
            fireSound(1053) // low alert
        case .customerLost:
            fireHaptic { notification.notificationOccurred(.warning) }
            fireSound(1073) // soft miss
        case .upgrade:
            fireHaptic { notification.notificationOccurred(.success) }
            fireSound(1001) // upgrade chime
        case .achievement:
            fireHaptic {
                rigidImpact.impactOccurred(intensity: 1.0)
                notification.notificationOccurred(.success)
            }
            fireSound(1022) // achievement fanfare
        case .dayEnd:
            fireHaptic { notification.notificationOccurred(.success) }
            fireSound(1005) // shop closing bell
        case .error:
            fireHaptic { notification.notificationOccurred(.error) }
            fireSound(1050)
        }
    }

    private func fireHaptic(_ block: () -> Void) {
        guard isHapticsEnabled else { return }
        block()
    }

    private func fireSound(_ systemSoundID: SystemSoundID) {
        guard isSoundEnabled else { return }
        AudioServicesPlaySystemSound(systemSoundID)
    }
}
