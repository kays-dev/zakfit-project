// Double du service des aliments : renvoie les aliments préparés (ou l'erreur) et garde les recherches et les fiches demandées.

import Foundation
@testable import ZakFit

final class StubFoodService: FoodServicing {
    
    var foods: [FoodResponse] = PreviewFoodService.foods
    var error: (any Error)?
    private(set) var searches: [(text: String, mine: Bool)] = []
    var createError: (any Error)?
    private(set) var createCalls: [CreateFoodRequest] = []
    // Fiche d'un aliment (F15) : le premier aliment préparé, ou l'erreur
    var fetchError: (any Error)?
    private(set) var fetchCalls: [UUID] = []
    
    func search(_ text: String, mine: Bool) async throws -> [FoodResponse] {
        
        searches.append((text, mine))
        
        if let error { throw error }
        
        return mine ? foods.filter(\.isMine) : foods
        
    }
    
    func fetchTypes() async throws -> [FoodListItemResponse] {
        
        ["breakfast_cereals", "eggs", "fruits"].map { FoodListItemResponse(id: UUID(), name: $0) }
        
    }
    
    // Comme l'API : l'aliment créé revient avec « g », « 100 g » et les unités choisies
    func createFood(_ request: CreateFoodRequest) async throws -> FoodResponse {
        
        createCalls.append(request)
        
        if let createError { throw createError }
        
        let measures = [PreviewFoodService.grams, FoodMeasureResponse(id: UUID(), unit: "100_g", grams: 100)] + request.measures.map { FoodMeasureResponse(id: UUID(), unit: $0.unit, grams: $0.grams) }
        
        return FoodResponse(id: UUID(), name: request.name, foodType: request.foodType, kcal100g: request.kcal100g, protein100g: request.protein100g, carbs100g: request.carbs100g, fat100g: request.fat100g, source: "custom", isMine: true, typicalUnit: request.measures.first?.unit ?? "100_g", typicalGrams: request.measures.first?.grams ?? 100, measures: measures)
        
    }
    
    func fetchFood(_ foodID: UUID) async throws -> FoodResponse {
        
        fetchCalls.append(foodID)
        
        if let fetchError { throw fetchError }
        
        return foods.first { $0.id == foodID } ?? foods[0]
        
    }
    
}
