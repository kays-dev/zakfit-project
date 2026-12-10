// Niveau d'activité physique habituel (calcul de l'objectif calorique).

import Foundation

enum ActivityLevel : String, Codable, CaseIterable, Sendable {
    case sedentary = "sedentary"
    case light = "light"
    case moderate = "moderate"
    case active = "active"
    case veryActive = "very_active"
}
