// Borne vers laquelle un objectif calorique calculé a été ramené (800 ou 6000 kcal).

import Foundation

enum CalorieBound : String, Codable, Sendable {
    case min = "min"
    case max = "max"
}
