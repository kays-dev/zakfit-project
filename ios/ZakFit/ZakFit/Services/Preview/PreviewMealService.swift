// Double du service des repas pour les aperçus Xcode : l'ajout réussit toujours, la journée a deux repas.

import Foundation

struct PreviewMealService: MealServicing {
    
    func addItem(_ request: AddMealItemRequest) async throws -> MealResponse {
        
        MealResponse(id: UUID(), mealType: request.mealType, total: .zero)
        
    }
    
    func fetchDay(_ day: Date, mealType: MealType?, minKcal: Int?) async throws -> DayMealsResponse {
        
        let meals = Self.meals.filter { meal in (mealType.map { meal.mealType == $0 } ?? true) && (minKcal.map { meal.total.kcal > Double($0) } ?? true) }
        
        return DayMealsResponse(date: day, meals: meals, total: Nutrients(kcal: 1060, protein: 56, carbs: 139, fat: 18), burnedKcal: 410, goal: .init(dailyCalories: 1920, proteinG: 130, carbsG: 200, fatG: 60), remainingKcal: 1270)
        
    }
    
    // Le 1er : repas et activité ; aujourd'hui : repas
    func fetchCalendar(month: Date) async throws -> [CalendarDayResponse] {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let first = Calendar.current.dateInterval(of: .month, for: month)?.start ?? month
        
        return [CalendarDayResponse(date: formatter.string(from: first), hasMeals: true, hasActivity: true), CalendarDayResponse(date: formatter.string(from: Date()), hasMeals: true, hasActivity: false)]
        
    }
    
    func updateItem(mealID: UUID, foodMeasureID: UUID, _ request: EditMealItemRequest) async throws { }
    
    func removeItem(mealID: UUID, foodMeasureID: UUID) async throws { }
    
    func deleteMeal(_ mealID: UUID) async throws { }
    
    // Petit-déjeuner et déjeuner des maquettes
    static let meals = [
        MealResponse(id: UUID(), mealType: .breakfast, items: [
            item("Flocons d'avoine", unit: "g", grams: 1, quantity: 60, kcal: 220),
            item("Banane", unit: "piece", grams: 120, quantity: 1, kcal: 200)
        ], total: Nutrients(kcal: 420, protein: 10, carbs: 75, fat: 5)),
        MealResponse(id: UUID(), mealType: .lunch, items: [
            item("Poulet rôti", unit: "g", grams: 1, quantity: 150, kcal: 290),
            item("Riz basmati, cuit", unit: "serving", grams: 200, quantity: 1, kcal: 350)
        ], total: Nutrients(kcal: 640, protein: 46, carbs: 64, fat: 13))
    ]
    
    private static func item(_ name: String, unit: String, grams: Double, quantity: Double, kcal: Double) -> MealItemResponse {
        
        MealItemResponse(foodMeasureId: UUID(), foodId: UUID(), foodName: name, unit: unit, gramsPerUnit: grams, quantity: quantity, nutrients: Nutrients(kcal: kcal, protein: 0, carbs: 0, fat: 0))
        
    }
    
}
