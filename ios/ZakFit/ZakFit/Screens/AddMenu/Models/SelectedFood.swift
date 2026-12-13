// Aliment choisi sur la fiche, en attente dans le cadre « Ajouter un aliment » : envoyé à l'API sur « Terminé ».

import Foundation

struct SelectedFood: Identifiable, Equatable {
    
    let id = UUID()
    let food: FoodResponse
    let measure: FoodMeasureResponse
    let quantity: Double
    let mealType: MealType
    
    // Poids total : quantité × grammes par unité
    var grams: Double {
        
        quantity * measure.grams
        
    }
    
    var nutrients: Nutrients {
        
        food.nutrients(forGrams: grams)
        
    }
    
    // Sous le nom, dans le cadre : « 161 kcal · 2 pièces (120 g) »
    var detailText: String {
        
        "\(Int(nutrients.kcal.rounded())) kcal · \(measure.portionText(quantity: quantity))"
        
    }
    
    //Corps de l'ajout pour le jour de l'iPhone
    func request(day: String) -> AddMealItemRequest {
        
        AddMealItemRequest(mealType: mealType, day: day, foodMeasureId: measure.id, quantity: quantity)
        
    }
    
}
