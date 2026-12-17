// Données envoyées par « Modifier l'aliment » : nouvelle quantité, et nouvelle mesure du même aliment si l'unité change.

import Vapor

struct EditMealItemDTO: Content {
    
    var quantity: Double
    // Absente ou identique : l'unité ne change pas
    var foodMeasureId: UUID?
    
    // Mêmes bornes que l'ajout (CDC 3.1) : arrondie à une décimale, strictement positive, 99 999,9 au plus
    func validate() throws -> Double {
        
        let rounded = (quantity * 10).rounded() / 10
        
        guard rounded > 0, rounded <= AddMealItemDTO.maxQuantity else {
            
            throw MealError.invalidData
            
        }
        
        return rounded
        
    }
    
}
