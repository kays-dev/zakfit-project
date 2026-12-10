// Mode de l'objectif calorique : saisi à la main ou calculé (formule de l'ADR-0007).

import Foundation

enum CalorieMode : String, Codable, CaseIterable, Sendable {
    case manual = "manual"
    case auto = "auto"
}
