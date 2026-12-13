// Créer un aliment en 2 étapes : nom, famille et méthode, puis ingrédients ou étiquette ; l'app ramène tout à 100 g (l'utilisateur ne saisit jamais « pour 100 g »).

import Foundation
import Observation

@MainActor
@Observable
final class CreateFoodViewModel {
    
    // Deux façons de remplir l'aliment (étape 1)
    enum Method: CaseIterable, Identifiable {
        
        case ingredients
        case label
        
        var id: Self { self }
        
        var title: String {
            
            switch self {
            
            case .ingredients : "À partir d'ingrédients"
            case .label : "Depuis une étiquette"
                
            }
            
        }
        
        var subtitle: String {
            
            switch self {
            
            case .ingredients : "Tu ajoutes ce que tu as mis dedans, l'app calcule tout."
            case .label : "Tu recopies les valeurs du paquet, telles qu'elles sont écrites."
                
            }
            
        }
        
    }
    
    static let lastStep = 2
    static let maxNameLength = 150
    
    // MARK: - État
    private(set) var step = 1
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    // Familles impossibles à charger : message et « Réessayer » sous le menu
    private(set) var typesError: String?
    // Recherche d'un ingrédient ouverte (même recherche qu'Ajouter un aliment)
    var isIngredientSearchPresented = false
    
    // MARK: - Données
    var name = ""
    var foodType: String?
    var method: Method = .ingredients
    private(set) var foodTypes: [String] = []
    
    // À partir d'ingrédients : poids total vide = la somme des ingrédients
    private(set) var ingredients: [Ingredient] = []
    var totalWeightText = ""
    var portionsText = "1"
    
    // Depuis une étiquette : valeurs pour le poids écrit sur le paquet ; énergie vide = calculée depuis les macros
    var labelGramsText = "100"
    var proteinText = ""
    var carbsText = ""
    var fatText = ""
    var kcalText = ""
    var portionText = ""
    
    private let service: any FoodServicing
    let dailyCalories: Int?
    
    init(service: any FoodServicing, dailyCalories: Int?) {
        
        self.service = service
        self.dailyCalories = dailyCalories
        
    }
    
    // MARK: - Sortie pour affichage
    
    var title: String {
        
        guard step == Self.lastStep else { return "Ton aliment" }
        
        return method == .ingredients ? "Ses ingrédients" : "Son étiquette"
        
    }
    
    var primaryButtonTitle: String {
        
        step == Self.lastStep ? "Créer l'aliment" : "Continuer"
        
    }
    
    var trimmedName: String {
        
        name.trimmingCharacters(in: .whitespacesAndNewlines)
        
    }
    
    var nameError: String? {
        
        trimmedName.count > Self.maxNameLength ? "150 caractères au maximum." : nil
        
    }
    
    // Somme des ingrédients (pré-remplit le poids total)
    var ingredientsGrams: Double {
        
        ingredients.map(\.grams).reduce(0, +)
        
    }
    
    var totalWeight: Double? {
        
        totalWeightText.isEmpty ? (ingredientsGrams > 0 ? ingredientsGrams : nil) : Self.number(totalWeightText)
        
    }
    
    var portions: Int? {
        
        Int(portionsText).flatMap { $0 > 0 ? $0 : nil }
        
    }
    
    // Énergie de l'étiquette calculée depuis les macros (indication du champ)
    var computedKcal: Double {
        
        Nutrients.energy(protein: Self.number(proteinText) ?? 0, carbs: Self.number(carbsText) ?? 0, fat: Self.number(fatText) ?? 0)
        
    }
    
    // Valeurs pour 100 g, calculées ; nil tant que la saisie est incomplète
    var per100g: Nutrients? {
        
        switch method {
        
        case .ingredients :
            guard !ingredients.isEmpty, let totalWeight, totalWeight > 0 else { return nil }
            
            return ingredients.map(\.nutrients).reduce(.zero, +).per100g(of: totalWeight)
        
        case .label :
            guard let grams = Self.number(labelGramsText), grams > 0,
                  let protein = Self.number(proteinText), let carbs = Self.number(carbsText), let fat = Self.number(fatText),
                  protein >= 0, carbs >= 0, fat >= 0 else { return nil }
            
            let kcal = kcalText.isEmpty ? Nutrients.energy(protein: protein, carbs: carbs, fat: fat) : (Self.number(kcalText) ?? -1)
            
            guard kcal >= 0 else { return nil }
            
            return Nutrients(kcal: kcal, protein: protein, carbs: carbs, fat: fat).per100g(of: grams)
            
        }
        
    }
    
    // Valeurs pour 100 g arrondies à une décimale : celles qui partent à l'API (et que la base enregistre)
    var roundedPer100g: Nutrients? {
        
        per100g.map { Nutrients(kcal: Self.round($0.kcal), protein: Self.round($0.protein), carbs: Self.round($0.carbs), fat: Self.round($0.fat)) }
        
    }
    
    // Message sous les valeurs : total des macros ou énergie hors bornes (pour 100 g, arrondis)
    var valuesError: String? {
        
        guard let per100g = roundedPer100g else { return nil }
        
        if per100g.protein + per100g.carbs + per100g.fat > 100 {
            
            return "Protéines, glucides et lipides dépassent 100 g pour 100 g : vérifie les valeurs."
            
        }
        
        return per100g.kcal > 900 ? "L'énergie dépasse 900 kcal pour 100 g : vérifie les valeurs." : nil
        
    }
    
    // Poids d'une portion : poids total ÷ portions, ou la portion de l'étiquette
    var portionGrams: Double? {
        
        switch method {
        
        case .ingredients : totalWeight.flatMap { total in portions.map { Self.round(total / Double($0)) } }.flatMap { $0 > 0 ? $0 : nil }
        case .label : Self.number(portionText).map(Self.round).flatMap { $0 > 0 ? $0 : nil }
            
        }
        
    }
    
    var canContinue: Bool {
        
        guard !isLoading else { return false }
        
        if step == 1 { return !trimmedName.isEmpty && nameError == nil && foodType != nil }
        
        return per100g != nil && valuesError == nil && (method == .label || portions != nil)
        
    }
    
    var ringProgress: Double {
        
        guard let dailyCalories, dailyCalories > 0, let per100g else { return 0 }
        
        return min(per100g.kcal / Double(dailyCalories), 1)
        
    }
    
    // Corps de la création : valeurs arrondies à une décimale, la portion en unité « serving »
    var request: CreateFoodRequest? {
        
        guard let per100g = roundedPer100g, let foodType else { return nil }
        
        let portion = portionGrams.map { CreateFoodMeasure(unit: "serving", grams: $0) }
        
        return CreateFoodRequest(name: trimmedName, foodType: foodType, kcal100g: per100g.kcal, protein100g: per100g.protein, carbs100g: per100g.carbs, fat100g: per100g.fat, measures: portion.map { [$0] } ?? [])
        
    }
    
    // MARK: - Intentions
    
    //Charger les familles (liste fixe de l'API), triées par leur libellé
    func loadTypes() async {
        
        guard foodTypes.isEmpty else { return }
        
        typesError = nil
        
        do {
            
            let types = try await service.fetchTypes()
            foodTypes = types.map(\.name).sorted { FoodTypeName.title(for: $0) < FoodTypeName.title(for: $1) }
            
        } catch {
            
            typesError = (error as? APIError)?.message ?? APIError.invalidResponse.message
            
        }
        
    }
    
    //Étape précédente (rien sur l'étape 1 : la croix ferme)
    func back() {
        
        guard step > 1 else { return }
        
        step -= 1
        errorMessage = nil
        
    }
    
    //Ingrédient choisi sur la fiche : il rejoint la liste, la recherche se ferme
    func add(_ ingredient: Ingredient) {
        
        ingredients.append(ingredient)
        isIngredientSearchPresented = false
        
    }
    
    func remove(_ ingredient: Ingredient) {
        
        ingredients.removeAll { $0.id == ingredient.id }
        
    }
    
    //« Continuer » puis « Créer l'aliment » : l'aliment créé revient pour ouvrir sa fiche ; un refus garde la saisie
    func next() async -> FoodResponse? {
        
        guard canContinue else { return nil }
        
        guard step == Self.lastStep else {
            
            step += 1
            return nil
            
        }
        
        guard let request else { return nil }
        
        isLoading = true
        errorMessage = nil
        
        defer { isLoading = false }
        
        do {
            
            return try await service.createFood(request)
            
        } catch {
            
            errorMessage = (error as? APIError)?.message ?? APIError.invalidResponse.message
            return nil
            
        }
        
    }
    
    //Nombre saisi avec une virgule ou un point ; nil si illisible
    private static func number(_ text: String) -> Double? {
        
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
        
    }
    
    private static func round(_ value: Double) -> Double {
        
        (value * 10).rounded() / 10
        
    }
    
}
