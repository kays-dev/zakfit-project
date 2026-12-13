// Ingrédient d'un aliment créé à partir d'ingrédients : un aliment, son unité et sa quantité (la liste n'est pas enregistrée, recettes en V2).

import Foundation

struct Ingredient: Identifiable, Equatable {
    
    let id = UUID()
    let food: FoodResponse
    let measure: FoodMeasureResponse
    let quantity: Double
    
    var grams: Double {
        
        quantity * measure.grams
        
    }
    
    var nutrients: Nutrients {
        
        food.nutrients(forGrams: grams)
        
    }
    
    // Sous le nom : « 100 g · 372 kcal »
    var detailText: String {
        
        "\(measure.portionText(quantity: quantity)) · \(Int(nutrients.kcal.rounded())) kcal"
        
    }
    
}
