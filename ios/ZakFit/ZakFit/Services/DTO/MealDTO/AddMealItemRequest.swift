// Corps de POST /main/meals/items : type de repas, jour de l'iPhone (AAAA-MM-JJ), mesure de l'aliment, quantité.

import Foundation

struct AddMealItemRequest: Encodable, Equatable {
    
    let mealType: MealType
    let day: String
    let foodMeasureId: UUID
    let quantity: Double
    
}
