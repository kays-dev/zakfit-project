// Fiche d'un aliment : unité et quantité, repas, apports calculés en direct ; « Ajouter » (ou « Enregistrer » pour une ligne de repas) renvoie l'aliment choisi au cadre.

import Foundation
import Observation

@MainActor
@Observable
final class FoodDetailViewModel {
    
    // Quantité de la base : DECIMAL(6,1)
    static let maxQuantity = 99_999.9
    
    // MARK: - État
    var quantityText: String
    var measure: FoodMeasureResponse
    var mealType: MealType
    
    // MARK: - Données
    let food: FoodResponse
    private let dailyCalories: Int?
    
    // Unité « g » par défaut (100 g), sinon la portion type (1)
    init(food: FoodResponse, mealType: MealType, dailyCalories: Int?) {
        
        self.food = food
        self.mealType = mealType
        self.dailyCalories = dailyCalories
        
        let measures = Self.choices(for: food)
        let start = measures.first(where: \.isGrams) ?? measures.first(where: { $0.unit == food.typicalUnit }) ?? measures.first
        
        measure = start ?? FoodMeasureResponse(id: UUID(), unit: "g", grams: 1)
        quantityText = start?.isGrams == false ? "1" : "100"
        
    }
    
    // Ligne d'un repas à modifier : son unité et sa quantité ; une unité absente du menu (« 100 g ») passe en grammes
    // (« g » existe pour tout aliment : créé d'office par l'API ; sinon, l'unité de la ligne est gardée)
    init(food: FoodResponse, item: MealItemResponse, mealType: MealType, dailyCalories: Int?) {
        
        self.food = food
        self.mealType = mealType
        self.dailyCalories = dailyCalories
        
        let measures = Self.choices(for: food)
        
        if let current = measures.first(where: { $0.id == item.foodMeasureId }) {
            
            measure = current
            quantityText = FoodMeasureResponse.format(item.quantity)
            
        } else {
            
            let grams = measures.first(where: \.isGrams) ?? FoodMeasureResponse(id: item.foodMeasureId, unit: item.unit, grams: item.gramsPerUnit)
            measure = grams
            quantityText = FoodMeasureResponse.format(item.quantity * item.gramsPerUnit / grams.grams)
            
        }
        
    }
    
    // MARK: - Sortie pour affichage
    
    // Unités du menu : grammes d'abord, sans « 100 g » (doublon des grammes)
    var measures: [FoodMeasureResponse] {
        
        Self.choices(for: food)
        
    }
    
    // Quantité saisie (virgule ou point), arrondie à une décimale ; nil si illisible
    var quantity: Double? {
        
        guard let value = Double(quantityText.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")) else { return nil }
        
        return (value * 10).rounded() / 10
        
    }
    
    // Message sous la quantité : vide, nulle ou négative, ou trop grande
    var quantityError: String? {
        
        guard let quantity, quantity > 0 else { return "Indique une quantité supérieure à 0." }
        guard quantity <= Self.maxQuantity else { return "Indique une quantité plus petite." }
        
        return nil
        
    }
    
    var canAdd: Bool {
        
        quantityError == nil && !measures.isEmpty
        
    }
    
    var nutrients: Nutrients {
        
        food.nutrients(forGrams: (quantityError == nil ? quantity ?? 0 : 0) * measure.grams)
        
    }
    
    var kcalText: String {
        
        "\(Int(nutrients.kcal.rounded()))"
        
    }
    
    // Arc de l'anneau : part de l'objectif du jour (vide sans objectif)
    var ringProgress: Double {
        
        guard let dailyCalories, dailyCalories > 0 else { return 0 }
        
        return min(nutrients.kcal / Double(dailyCalories), 1)
        
    }
    
    // « Pour 2 pièces (120 g) · 134 kcal pour 100 g »
    var portionLine: String {
        
        let portion = quantityError == nil ? measure.portionText(quantity: quantity ?? 0) : "0 g"
        
        return "Pour \(portion) · \(Int(food.kcal100g.rounded())) kcal pour 100 g"
        
    }
    
    var addTitle: String {
        
        "Ajouter \(mealType.destination)"
        
    }
    
    // Pas des boutons − et + : 10 (g, ml, cl), ou 1 portion
    private var step: Double {
        
        measure.countsByTen ? 10 : 1
        
    }
    
    var canDecrement: Bool {
        
        (quantity ?? 0) > step
        
    }
    
    // MARK: - Intentions
    
    //Ajouter un pas à la quantité (sans dépasser le maximum)
    func increment() {
        
        quantityText = FoodMeasureResponse.format(min((quantity ?? 0) + step, Self.maxQuantity))
        
    }
    
    //Retirer un pas, sans descendre à 0
    func decrement() {
        
        guard canDecrement else { return }
        
        quantityText = FoodMeasureResponse.format((quantity ?? 0) - step)
        
    }
    
    //Changer d'unité en gardant le même poids : 2 pièces de 60 g deviennent 120 g
    func select(_ newMeasure: FoodMeasureResponse) {
        
        let grams = quantityError == nil ? (quantity ?? 0) * measure.grams : 0
        measure = newMeasure
        
        let converted = (grams / newMeasure.grams * 10).rounded() / 10
        quantityText = FoodMeasureResponse.format(converted > 0 ? converted : (newMeasure.isGrams ? 100 : 1))
        
    }
    
    //Aliment choisi, pour le cadre ; nil si la quantité est invalide
    func makeSelection() -> SelectedFood? {
        
        guard canAdd, let quantity else { return nil }
        
        return SelectedFood(food: food, measure: measure, quantity: quantity, mealType: mealType)
        
    }
    
    //Grammes d'abord, puis les portions par poids ; « 100 g » est retiré
    private static func choices(for food: FoodResponse) -> [FoodMeasureResponse] {
        
        food.measures
            .filter { $0.unit != "100_g" }
            .sorted { ($0.isGrams ? 0 : $0.grams) < ($1.isGrams ? 0 : $1.grams) }
            
    }
    
}
