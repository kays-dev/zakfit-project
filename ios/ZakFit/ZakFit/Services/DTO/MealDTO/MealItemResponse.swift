// Ligne d'un repas : aliment, unité, quantité et apports.

import Foundation

struct MealItemResponse: Decodable, Identifiable {
    
    let foodMeasureId: UUID
    let foodId: UUID
    let foodName: String
    let unit: String
    let gramsPerUnit: Double
    let quantity: Double
    let nutrients: Nutrients
    
    var id: UUID { foodMeasureId }
    
    // Portion lisible (maquettes) : « 150 g », « 1 banane · 120 g »
    var portionText: String {
        
        guard unit != "g" else { return "\(FoodMeasureResponse.format(quantity)) g" }
        
        return "\(FoodMeasureResponse.format(quantity)) \(FoodUnitName.title(for: unit, quantity: quantity)) · \(FoodMeasureResponse.format(quantity * gramsPerUnit)) g"
        
    }
    
}
