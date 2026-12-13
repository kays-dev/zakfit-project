// Aliment renvoyé par la recherche : valeurs pour 100 g, mesure type (« 1 pièce (55 g) »), famille (emoji de l'app), source, et s'il appartient à l'utilisateur.

import Fluent
import Vapor

struct FoodResponseDTO: Content {
    
    var id: UUID
    var name: String
    var foodType: String
    var kcal100g: Double
    var protein100g: Double
    var carbs100g: Double
    var fat100g: Double
    var source: FoodSource
    var isMine: Bool
    // Mesure affichée sous le nom : une portion type de l'aliment, sinon 100 g
    var typicalUnit: String
    var typicalGrams: Double
    // Unités prévues pour l'aliment (choix de la quantité sur la fiche)
    var measures: [FoodMeasureResponseDTO]
    
}

struct FoodMeasureResponseDTO: Content {
    
    var id: UUID
    var unit: String
    var grams: Double
    
}

extension Food {
    
    // Unités qui parlent à l'utilisateur, par ordre de préférence (g et 100 g ne sont pas des portions)
    private static let typicalUnits = ["piece", "serving", "slice", "bowl", "glass", "cup", "tablespoon", "teaspoon"]
    
    // Mesure type de l'aliment (mesures chargées avec leur unité), ou nil pour 100 g
    var typicalMeasure: FoodMeasure? {
        
        guard let measures = $measures.value else { return nil }
        
        return Self.typicalUnits.lazy.compactMap { unit in measures.first { $0.foodUnit.name == unit } }.first
        
    }
    
    // L'aliment est « à moi » s'il a été créé par l'utilisateur du jeton
    func toDTO(for userID: UUID) throws -> FoodResponseDTO {
        
        FoodResponseDTO(
            id: try requireID(),
            name: name,
            foodType: foodType.name,
            kcal100g: kcal100g,
            protein100g: protein100g,
            carbs100g: carbs100g,
            fat100g: fat100g,
            source: source,
            isMine: $user.id == userID,
            typicalUnit: typicalMeasure?.foodUnit.name ?? "100_g",
            typicalGrams: typicalMeasure?.gramsPerUnit ?? 100,
            measures: try ($measures.value ?? []).map { FoodMeasureResponseDTO(id: try $0.requireID(), unit: $0.foodUnit.name, grams: $0.gramsPerUnit) }
        )
        
    }
    
}
