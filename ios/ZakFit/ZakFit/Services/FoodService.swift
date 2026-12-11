// Service des aliments : recherche dans Ciqual et dans « Mes aliments » (route protégée).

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
    
}
