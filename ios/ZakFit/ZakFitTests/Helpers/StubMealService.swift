// Double du service des repas : garde les ajouts reçus, et peut échouer à partir d'un ajout donné ; renvoie la journée préparée.

import Foundation
@testable import ZakFit

final class StubMealService: MealServicing {
    
    var error: (any Error)?
    // Numéro (à partir de 0) du premier ajout qui échoue ; nil : tous échouent si error est préparée
    var failFrom: Int?
    private(set) var addCalls: [AddMealItemRequest] = []
    // Journée renvoyée par fetchDay, et demandes reçues (jour, type, calories minimales)
    var day = DayMealsResponse(date: Date(), meals: [], total: .zero, burnedKcal: 0, goal: nil, remainingKcal: nil)
    var dayError: (any Error)?
    private(set) var dayCalls: [(day: Date, mealType: MealType?, minKcal: Int?)] = []
    // Réponse selon les filtres (sinon `day`), et attente avant chaque réponse, par numéro d'appel (réseau lent)
    var dayFor: ((MealType?, Int?) -> DayMealsResponse)?
    var delays: [Duration] = []
    // Jours notés renvoyés par fetchCalendar, et mois demandés
    var calendarDays: [CalendarDayResponse] = []
    private(set) var calendarCalls: [Date] = []
    
    func addItem(_ request: AddMealItemRequest) async throws -> MealResponse {
        
        defer { addCalls.append(request) }
        
        if let error, addCalls.count >= (failFrom ?? 0) { throw error }
        
        return MealResponse(id: UUID(), mealType: request.mealType, total: .zero)
        
    }
    
    func fetchDay(_ day: Date, mealType: MealType?, minKcal: Int?) async throws -> DayMealsResponse {
        
        let call = dayCalls.count
        dayCalls.append((day, mealType, minKcal))
        
        if call < delays.count { try? await Task.sleep(for: delays[call]) }
        
        if let dayError { throw dayError }
        
        return dayFor?(mealType, minKcal) ?? self.day
        
    }
    
    func fetchCalendar(month: Date) async throws -> [CalendarDayResponse] {
        
        calendarCalls.append(month)
        
        if let dayError { throw dayError }
        
        return calendarDays
        
    }
    
}
