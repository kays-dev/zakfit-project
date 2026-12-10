/// Niveau d'activité physique habituel (calcul de l'objectif calorique).
enum ActivityLevel: String, Codable, CaseIterable, Sendable {
    case sedentary, light, moderate, active
    case veryActive = "very_active"
}
