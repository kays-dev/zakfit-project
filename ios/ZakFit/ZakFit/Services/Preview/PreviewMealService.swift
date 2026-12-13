// Double du service des repas pour les aperçus Xcode : l'ajout réussit toujours.

import Foundation

struct PreviewMealService: MealServicing {
    
    func addItem(_ request: AddMealItemRequest) async throws -> MealResponse {
        
        MealResponse(id: UUID(), mealType: request.mealType, total: .zero)
        
    }
    
}
