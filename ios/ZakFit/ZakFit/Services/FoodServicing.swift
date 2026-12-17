// Ce que l'app attend du service des aliments : le vrai service dans l'app, un double dans les tests.

import Foundation

protocol FoodServicing {
    
    func search(_ text: String, mine: Bool) async throws -> [FoodResponse]
    func fetchTypes() async throws -> [FoodListItemResponse]
    func createFood(_ request: CreateFoodRequest) async throws -> FoodResponse
    func fetchFood(_ foodID: UUID) async throws -> FoodResponse
    
}
