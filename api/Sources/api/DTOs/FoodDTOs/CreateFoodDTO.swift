// Données envoyées par « Créer un aliment » : nom, famille, valeurs pour 100 g, unités choisies (jamais l'utilisateur : c'est celui du jeton).

import Vapor

struct CreateFoodDTO: Content, Validatable {
    
    var name: String
    var foodType: String
    var kcal100g: Double
    var protein100g: Double
    var carbs100g: Double
    var fat100g: Double
    // Unités en plus de « g » et « 100 g » (créées d'office), avec leur poids
    var measures: [CreateFoodMeasureDTO]?
    
    // Unités créées d'office pour chaque aliment personnalisé, avec leur poids
    static let defaultMeasures: [(unit: String, grams: Double)] = [("g", 1), ("100_g", 100)]
    
    // Poids d'une unité : comme une quantité de la base, DECIMAL(6,1)
    static let maxGrams = 99_999.9
    
    // Règles de chaque champ : chaque message nomme le champ à corriger (ADR-0017)
    static func validations(_ validations: inout Validations) {
        
        validations.add("name", as: String.self, is: .notBlank && .count(...150), customFailureDescription: "Nom obligatoire (150 caractères au maximum)")
        validations.add("foodType", as: String.self, is: .notBlank, customFailureDescription: "Famille à choisir dans la liste")
        validations.add("kcal100g", as: Double.self, is: .range(0...900), customFailureDescription: "Énergie entre 0 et 900 kcal pour 100 g")
        validations.add("protein100g", as: Double.self, is: .range(0...100), customFailureDescription: "Protéines entre 0 et 100 g pour 100 g")
        validations.add("carbs100g", as: Double.self, is: .range(0...100), customFailureDescription: "Glucides entre 0 et 100 g pour 100 g")
        validations.add("fat100g", as: Double.self, is: .range(0...100), customFailureDescription: "Lipides entre 0 et 100 g pour 100 g")
        
    }
    
    // Nom enregistré sans espaces autour
    var trimmedName: String {
        
        name.trimmingCharacters(in: .whitespacesAndNewlines)
        
    }
    
    // Règles entre les champs : total des macros, unités en double ou déjà créées d'office, poids
    func validateRules() throws {
        
        guard protein100g + carbs100g + fat100g <= 100 else { throw FoodError.macrosOverLimit }
        
        let units = (measures ?? []).map(\.unit)
        let defaults = Self.defaultMeasures.map(\.unit)
        
        guard Set(units).count == units.count,
              !units.contains(where: defaults.contains),
              (measures ?? []).allSatisfy({ $0.grams > 0 && $0.grams <= Self.maxGrams }) else {
            
            throw FoodError.invalidMeasures
            
        }
        
    }
    
}

struct CreateFoodMeasureDTO: Content {
    
    var unit: String
    var grams: Double
    
}
