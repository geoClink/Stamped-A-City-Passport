//
//  HapticManager.swift
//  Stamped
//
//  Created by George Clinkscales on 2/1/26.
//

import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Haptics by moment, never by strength. The strengths live in `trigger(_:)` below, the one place to change how a moment feels.
enum HapticMoment: Sendable {
    /// A small choice: a tab, chip, row, toggle or picker step
    case tap
    /// Something flips: marking a place visited, swapping a converter, collapsing every list
    case toggle
    /// Putting away a hint or overlay for good
    case dismiss
    /// Something worked: a stamp earned, a place added, a trip saved, a right answer
    case done
    /// Taking something back: un-marking a visited place
    case undo
    /// A wrong answer or a failed action
    case error
}

@MainActor
final class HapticManager {
    static let shared = HapticManager()
    static let settingsKey = "haptics_enabled"

    @AppStorage(HapticManager.settingsKey) var hapticsEnabled = true

    private init() {
        UserDefaults.standard.register(defaults: [
            HapticManager.settingsKey: true
        ])
    }

    func trigger(_ moment: HapticMoment) {
        guard hapticsEnabled else { return }
        #if os(iOS)
        switch moment {
        case .tap: UISelectionFeedbackGenerator().selectionChanged()
        case .toggle: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .dismiss: UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .done: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .undo: UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .error: UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        #endif
    }
}
