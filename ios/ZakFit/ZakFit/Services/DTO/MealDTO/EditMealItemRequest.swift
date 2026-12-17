// Corps de PATCH /main/meals/{mealId}/items/{foodMeasureId} : nouvelle quantité, mesure du même aliment (unité), type de repas (F35 : un autre repas du même jour).

import Foundation

struct EditMealItemRequest: Encodable, Equatable {
    
    let quantity: Double
    let foodMeasureId: UUID
    let mealType: MealType
    
}
