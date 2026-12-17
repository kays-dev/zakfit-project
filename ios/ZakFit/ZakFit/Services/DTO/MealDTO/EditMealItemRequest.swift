// Corps de PATCH /main/meals/{mealId}/items/{foodMeasureId} : nouvelle quantité, et nouvelle mesure du même aliment si l'unité change.

import Foundation

struct EditMealItemRequest: Encodable, Equatable {
    
    let quantity: Double
    let foodMeasureId: UUID
    
}
