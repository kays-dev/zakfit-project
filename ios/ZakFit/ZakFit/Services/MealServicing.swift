// Ce que l'app attend du service des repas : le vrai service dans l'app, un double dans les tests.

import Foundation

protocol MealServicing {
    
    func addItem(_ request: AddMealItemRequest) async throws -> MealResponse
    func fetchDay(_ day: Date, mealType: MealType?, minKcal: Int?) async throws -> DayMealsResponse
    func fetchCalendar(month: Date) async throws -> [CalendarDayResponse]
    
}
