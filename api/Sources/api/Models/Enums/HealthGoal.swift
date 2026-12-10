// Objectif de santé.

import Foundation

enum HealthGoal : String, Codable, CaseIterable, Sendable {
    case lose = "lose"
    case maintain = "maintain"
    case gain = "gain"
}
