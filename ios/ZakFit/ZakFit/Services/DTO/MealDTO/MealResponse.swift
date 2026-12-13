// Repas renvoyé par l'API : son type, ses lignes et ses totaux (après un ajout, et dans la journée de l'écran Repas).

import Foundation

struct MealResponse: Decodable, Identifiable {
    
    let id: UUID
    let mealType: MealType
    var items: [MealItemResponse] = []
    let total: Nutrients
    
}
