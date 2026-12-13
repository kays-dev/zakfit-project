// Double du service des repas : garde les ajouts reçus, et peut échouer à partir d'un ajout donné.

import Foundation
@testable import ZakFit

final class StubMealService: MealServicing {
    
    var error: (any Error)?
    // Numéro (à partir de 0) du premier ajout qui échoue ; nil : tous échouent si error est préparée
    var failFrom: Int?
    private(set) var addCalls: [AddMealItemRequest] = []
    
    func addItem(_ request: AddMealItemRequest) async throws -> MealResponse {
        
        defer { addCalls.append(request) }
        
        if let error, addCalls.count >= (failFrom ?? 0) { throw error }
        
        return MealResponse(id: UUID(), mealType: request.mealType, total: .zero)
        
    }
    
}
