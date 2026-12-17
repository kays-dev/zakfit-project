// Service des repas : ajout d'un aliment au repas du jour, repas d'une journée, jours notés d'un mois, modification et suppression (routes protégées).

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
    
    // MARK: Lire les jours notés d'un mois (points du calendrier), dans le fuseau de l'iPhone
    func fetchCalendar(month: Date) async throws -> [CalendarDayResponse] {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM"
        
        return try await apiClient.request(path: "main/meals/calendar", query: ["month": formatter.string(from: month), "tz": TimeZone.current.identifier])
        
    }
    
    // MARK: Changer la quantité ou l'unité d'une ligne (l'écran recharge ensuite la journée)
    func updateItem(mealID: UUID, foodMeasureID: UUID, _ request: EditMealItemRequest) async throws {
        
        _ = try await apiClient.perform(path: "main/meals/\(mealID.uuidString)/items/\(foodMeasureID.uuidString)", method: .patch, body: request)
        
    }
    
    // MARK: Retirer une ligne ; la dernière supprime le repas (204)
    func removeItem(mealID: UUID, foodMeasureID: UUID) async throws {
        
        _ = try await apiClient.perform(path: "main/meals/\(mealID.uuidString)/items/\(foodMeasureID.uuidString)", method: .delete)
        
    }
    
    // MARK: Supprimer un repas et ses lignes
    func deleteMeal(_ mealID: UUID) async throws {
        
        _ = try await apiClient.perform(path: "main/meals/\(mealID.uuidString)", method: .delete)
        
    }
    
}
