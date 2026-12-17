// Double du service des repas pour les aperçus Xcode : l'ajout réussit toujours, la journée a deux repas ;
// modifier, déplacer, retirer une ligne et supprimer un repas changent la journée, gardée en mémoire le temps de l'aperçu (F35).

import Foundation

final class PreviewMealService: MealServicing {
    
    // Journée de l'aperçu, modifiable
    private var stored = PreviewMealService.meals
    
    func addItem(_ request: AddMealItemRequest) async throws -> MealResponse {
        
        MealResponse(id: UUID(), mealType: request.mealType, total: .zero)
        
    }
    
    func fetchDay(_ day: Date, mealType: MealType?, minKcal: Int?) async throws -> DayMealsResponse {
        
        let meals = stored.filter { meal in (mealType.map { meal.mealType == $0 } ?? true) && (minKcal.map { meal.total.kcal > Double($0) } ?? true) }
        let total = stored.map(\.total).reduce(.zero) { Nutrients(kcal: $0.kcal + $1.kcal, protein: $0.protein + $1.protein, carbs: $0.carbs + $1.carbs, fat: $0.fat + $1.fat) }
        
        return DayMealsResponse(date: day, meals: meals, total: total, burnedKcal: 410, goal: .init(dailyCalories: 1920, proteinG: 130, carbsG: 200, fatG: 60), remainingKcal: 1920 - total.kcal + 410)
        
    }
    
    // Le 1er : repas et activité ; aujourd'hui : repas
    func fetchCalendar(month: Date) async throws -> [CalendarDayResponse] {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let first = Calendar.current.dateInterval(of: .month, for: month)?.start ?? month
        
        return [CalendarDayResponse(date: formatter.string(from: first), hasMeals: true, hasActivity: true), CalendarDayResponse(date: formatter.string(from: Date()), hasMeals: true, hasActivity: false)]
        
    }
    
    // Nouvelle quantité (kcal au prorata du poids), unité, et repas du type demandé (créé au besoin) ; un repas vidé disparaît
    func updateItem(mealID: UUID, foodMeasureID: UUID, _ request: EditMealItemRequest) async throws {
        
        guard let item = stored.first(where: { $0.id == mealID })?.items.first(where: { $0.foodMeasureId == foodMeasureID }) else { return }
        
        let measure = PreviewFoodService.foods.flatMap(\.measures).first { $0.id == request.foodMeasureId }
        let grams = measure?.grams ?? item.gramsPerUnit
        // Apports au prorata du nouveau poids
        let ratio = item.quantity * item.gramsPerUnit > 0 ? request.quantity * grams / (item.quantity * item.gramsPerUnit) : 0
        let nutrients = Nutrients(kcal: item.nutrients.kcal * ratio, protein: item.nutrients.protein * ratio, carbs: item.nutrients.carbs * ratio, fat: item.nutrients.fat * ratio)
        let moved = MealItemResponse(foodMeasureId: request.foodMeasureId, foodId: item.foodId, foodName: item.foodName, unit: measure?.unit ?? item.unit, gramsPerUnit: grams, quantity: request.quantity, nutrients: nutrients)
        
        try await removeItem(mealID: mealID, foodMeasureID: foodMeasureID)
        
        if let index = stored.firstIndex(where: { $0.mealType == request.mealType }) {
            
            stored[index] = Self.meal(stored[index], items: stored[index].items + [moved])
            
        } else {
            
            stored.append(Self.meal(MealResponse(id: UUID(), mealType: request.mealType, total: .zero), items: [moved]))
            stored.sort { MealType.allCases.firstIndex(of: $0.mealType) ?? 0 < MealType.allCases.firstIndex(of: $1.mealType) ?? 0 }
            
        }
        
    }
    
    func removeItem(mealID: UUID, foodMeasureID: UUID) async throws {
        
        guard let index = stored.firstIndex(where: { $0.id == mealID }) else { return }
        
        let items = stored[index].items.filter { $0.foodMeasureId != foodMeasureID }
        
        if items.isEmpty { stored.remove(at: index) } else { stored[index] = Self.meal(stored[index], items: items) }
        
    }
    
    func deleteMeal(_ mealID: UUID) async throws {
        
        stored.removeAll { $0.id == mealID }
        
    }
    
    // Repas avec ses nouvelles lignes ; total recalculé sur les 4 apports
    private static func meal(_ meal: MealResponse, items: [MealItemResponse]) -> MealResponse {
        
        let total = items.map(\.nutrients).reduce(.zero) { Nutrients(kcal: $0.kcal + $1.kcal, protein: $0.protein + $1.protein, carbs: $0.carbs + $1.carbs, fat: $0.fat + $1.fat) }
        
        return MealResponse(id: meal.id, mealType: meal.mealType, items: items, total: total)
        
    }
    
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
