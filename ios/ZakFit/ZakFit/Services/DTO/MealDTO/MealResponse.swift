// Repas renvoyé après un ajout : son type et ses totaux (les lignes servent à l'écran Repas, F16).

import Foundation

struct MealResponse: Decodable {
    
    let id: UUID
    let mealType: MealType
    let total: Nutrients
    
}
