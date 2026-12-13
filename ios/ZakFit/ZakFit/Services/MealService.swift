// Service des repas : ajout d'un aliment au repas du jour, repas d'une journée (routes protégées).

import Foundation

struct MealService: MealServicing {
    
    let apiClient: APIClient
    
    // MARK: Ajouter un aliment au repas du type et du jour (créé au besoin par l'API)
    func addItem(_ request: AddMealItemRequest) async throws -> MealResponse {
        
        try await apiClient.request(path: "main/meals/items", method: .post, body: request)
        
    }
    
    // MARK: Lire les repas d'une journée : jour et fuseau de l'iPhone (ADR-0010), filtres appliqués par l'API
    func fetchDay(_ day: Date, mealType: MealType?, minKcal: Int?) async throws -> DayMealsResponse {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        
        return try await apiClient.request(path: "main/meals", query: [
            "date": formatter.string(from: day),
            "tz": TimeZone.current.identifier,
            "mealType": mealType?.rawValue,
            "minKcal": minKcal.map(String.init)
        ])
        
    }
    
}
