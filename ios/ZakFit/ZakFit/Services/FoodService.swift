// Service des aliments : recherche dans Ciqual et dans « Mes aliments », familles, création d'un aliment personnalisé, fiche d'un aliment (routes protégées).

import Foundation

struct FoodService: FoodServicing {
    
    let apiClient: APIClient
    
    // Nombre d'aliments par recherche
    private static let perPage = "30"
    
    // MARK: Chercher des aliments (mine = « Mes aliments », avec ou sans texte)
    func search(_ text: String, mine: Bool) async throws -> [FoodResponse] {
        
        let query: [String: String?] = [
            "q": text.isEmpty ? nil : text,
            "mine": mine ? "true" : nil,
            "per": Self.perPage
        ]
        let page: FoodPage = try await apiClient.request(path: "main/foods", query: query)
        
        return page.items
        
    }
    
    // MARK: Lister les familles d'aliments (clés anglaises, traduites par l'app)
    func fetchTypes() async throws -> [FoodListItemResponse] {
        
        try await apiClient.request(path: "main/food-types")
        
    }
    
    // MARK: Créer un aliment personnalisé (« g » et « 100 g » créés d'office par l'API)
    func createFood(_ request: CreateFoodRequest) async throws -> FoodResponse {
        
        try await apiClient.request(path: "main/foods", method: .post, body: request)
        
    }
    
    // MARK: Lire un aliment et ses unités (modifier une ligne de repas)
    func fetchFood(_ foodID: UUID) async throws -> FoodResponse {
        
        try await apiClient.request(path: "main/foods/\(foodID.uuidString)")
        
    }
    
}
