// Double du service des aliments pour les aperçus Xcode : quelques œufs, dont un à moi.

import Foundation

struct PreviewFoodService: FoodServicing {
    
    // Mesure en grammes, prévue pour chaque aliment
    static let grams = FoodMeasureResponse(id: UUID(), unit: "g", grams: 1)
    
    static let foods = [
        FoodResponse(id: UUID(), name: "Mes œufs brouillés", foodType: "eggs", kcal100g: 182, protein100g: 12, carbs100g: 1, fat100g: 14, source: "custom", isMine: true, typicalUnit: "serving", typicalGrams: 150, measures: [grams, FoodMeasureResponse(id: UUID(), unit: "serving", grams: 150)]),
        FoodResponse(id: UUID(), name: "Œuf, entier, cuit dur", foodType: "eggs", kcal100g: 134, protein100g: 13, carbs100g: 0.5, fat100g: 9, source: "ciqual", isMine: false, typicalUnit: "piece", typicalGrams: 60, measures: [grams, FoodMeasureResponse(id: UUID(), unit: "piece", grams: 60)]),
        FoodResponse(id: UUID(), name: "Œuf, blanc, cuit", foodType: "eggs", kcal100g: 48, protein100g: 11, carbs100g: 0.7, fat100g: 0.2, source: "ciqual", isMine: false, typicalUnit: "100_g", typicalGrams: 100, measures: [grams])
    ]
    
    func search(_ text: String, mine: Bool) async throws -> [FoodResponse] {
        
        mine ? Self.foods.filter(\.isMine) : Self.foods
        
    }
    
}
