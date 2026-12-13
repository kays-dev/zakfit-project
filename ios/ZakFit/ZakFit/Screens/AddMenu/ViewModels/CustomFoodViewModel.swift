// Aliment personnalisé (« Personnaliser » sur la fiche) : pré-rempli avec l'aliment d'origine, on change ce qui diffère ; « Ajouter » le crée dans Mes aliments puis l'ajoute au repas.

import Foundation
import Observation

@MainActor
@Observable
final class CustomFoodViewModel {
    
    // MARK: - État
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    
    // MARK: - Données
    var name: String
    var proteinText: String
    var carbsText: String
    var fatText: String
    // Énergie pré-remplie avec celle de l'origine ; vide = calculée depuis les macros
    var kcalText: String
    // Quantité, unité et repas : les mêmes que sur la fiche, avec les portions de l'origine
    let portion: FoodDetailViewModel
    let original: FoodResponse
    
    private let service: any FoodServicing
    
    init(food: FoodResponse, mealType: MealType, dailyCalories: Int?, service: any FoodServicing) {
        
        original = food
        name = food.name
        proteinText = FoodMeasureResponse.format(food.protein100g)
        carbsText = FoodMeasureResponse.format(food.carbs100g)
        fatText = FoodMeasureResponse.format(food.fat100g)
        kcalText = FoodMeasureResponse.format(food.kcal100g)
        portion = FoodDetailViewModel(food: food, mealType: mealType, dailyCalories: dailyCalories)
        self.service = service
        
    }
    
    // MARK: - Sortie pour affichage
    
    // Encart du haut : « Pré-rempli avec « … » »
    var prefilledMessage: String {
        
        "Pré-rempli avec « \(original.name) ». Change ce qui diffère : il rejoindra « Mes aliments »."
        
    }
    
    var trimmedName: String {
        
        name.trimmingCharacters(in: .whitespacesAndNewlines)
        
    }
    
    var computedKcal: Double {
        
        Nutrients.energy(protein: Self.number(proteinText) ?? 0, carbs: Self.number(carbsText) ?? 0, fat: Self.number(fatText) ?? 0)
        
    }
    
    // Valeurs pour 100 g saisies ; nil si un champ est illisible ou négatif
    var per100g: Nutrients? {
        
        guard let protein = Self.number(proteinText), let carbs = Self.number(carbsText), let fat = Self.number(fatText),
              protein >= 0, carbs >= 0, fat >= 0 else { return nil }
        
        let kcal = kcalText.isEmpty ? computedKcal : (Self.number(kcalText) ?? -1)
        
        // Arrondies à une décimale : celles qui partent à l'API (et que la base enregistre)
        return kcal >= 0 ? Nutrients(kcal: Self.round(kcal), protein: Self.round(protein), carbs: Self.round(carbs), fat: Self.round(fat)) : nil
        
    }
    
    // Même contrôle que Créer un aliment : total des macros et énergie pour 100 g
    var valuesError: String? {
        
        guard let per100g else { return "Indique des valeurs positives." }
        
        if per100g.protein + per100g.carbs + per100g.fat > 100 {
            
            return "Protéines, glucides et lipides dépassent 100 g pour 100 g : vérifie les valeurs."
            
        }
        
        return per100g.kcal > 900 ? "L'énergie dépasse 900 kcal pour 100 g : vérifie les valeurs." : nil
        
    }
    
    var nameError: String? {
        
        trimmedName.count > CreateFoodViewModel.maxNameLength ? "150 caractères au maximum." : nil
        
    }
    
    var canAdd: Bool {
        
        !isLoading && !trimmedName.isEmpty && nameError == nil && valuesError == nil && portion.canAdd
        
    }
    
    // Corps de la création : même famille, nouvelles valeurs, portions de l'origine (hors « g » et « 100 g », créées d'office)
    var request: CreateFoodRequest? {
        
        guard let per100g else { return nil }
        
        let measures = original.measures
            .filter { !["g", "100_g"].contains($0.unit) }
            .map { CreateFoodMeasure(unit: $0.unit, grams: $0.grams) }
        
        return CreateFoodRequest(name: trimmedName, foodType: original.foodType, kcal100g: per100g.kcal, protein100g: per100g.protein, carbs100g: per100g.carbs, fat100g: per100g.fat, measures: measures)
        
    }
    
    // MARK: - Intentions
    
    //Créer l'aliment, puis le renvoyer choisi avec la même unité, la même quantité et le même repas ; un refus garde la saisie
    func add() async -> SelectedFood? {
        
        guard canAdd, let request, let quantity = portion.quantity else { return nil }
        
        isLoading = true
        errorMessage = nil
        
        defer { isLoading = false }
        
        do {
            
            let food = try await service.createFood(request)
            
            // Même unité que sur l'écran ; sinon la même quantité en grammes (l'aliment est déjà créé)
            if let measure = food.measures.first(where: { $0.unit == portion.measure.unit }) {
                
                return SelectedFood(food: food, measure: measure, quantity: quantity, mealType: portion.mealType)
                
            }
            
            guard let grams = food.measures.first(where: \.isGrams) else {
                
                errorMessage = APIError.invalidResponse.message
                return nil
                
            }
            
            return SelectedFood(food: food, measure: grams, quantity: Self.round(quantity * portion.measure.grams), mealType: portion.mealType)
            
        } catch {
            
            errorMessage = (error as? APIError)?.message ?? APIError.invalidResponse.message
            return nil
            
        }
        
    }
    
    private static func number(_ text: String) -> Double? {
        
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
        
    }
    
    private static func round(_ value: Double) -> Double {
        
        (value * 10).rounded() / 10
        
    }
    
}
