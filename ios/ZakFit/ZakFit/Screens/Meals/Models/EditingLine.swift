// Ligne de repas ouverte dans la fiche de l'aliment : le repas, la ligne, et l'aliment relu avec ses unités.

import Foundation

struct EditingLine: Identifiable {
    
    let meal: MealResponse
    let item: MealItemResponse
    let food: FoodResponse
    
    // Le même aliment dans la même unité peut être dans deux repas
    var id: String { "\(meal.id)-\(item.foodMeasureId)" }
    
}
