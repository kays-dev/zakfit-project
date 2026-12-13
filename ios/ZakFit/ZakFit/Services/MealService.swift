// Service des repas : ajout d'un aliment au repas du jour (route protégée).

import Foundation

struct MealService: MealServicing {
    
    let apiClient: APIClient
    
    // MARK: Ajouter un aliment au repas du type et du jour (créé au besoin par l'API)
    func addItem(_ request: AddMealItemRequest) async throws -> MealResponse {
        
        try await apiClient.request(path: "main/meals/items", method: .post, body: request)
        
    }
    
}
