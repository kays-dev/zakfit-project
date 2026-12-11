// Aliment renvoyé par la recherche (valeurs pour 100 g).

import Foundation

struct FoodResponse: Decodable, Identifiable, Hashable {
    
    let id: UUID
    let name: String
    let foodType: String
    let kcal100g: Double
    let protein100g: Double
    let carbs100g: Double
    let fat100g: Double
    let source: String
    let isMine: Bool
    let typicalUnit: String
    let typicalGrams: Double
    
    // Emoji de la famille
    var emoji: String {
        
        FoodTypeEmoji.emoji(for: foodType)
        
    }
    
    // Sous le nom (maquettes) : les kcal d'une portion type, « 77 kcal · 1 pièce (55 g) », sinon « 140 kcal · 100 g »
    var kcalText: String {
        
        let kcal = Int((kcal100g * typicalGrams / 100).rounded())
        let grams = Int(typicalGrams.rounded())
        
        guard let unit = Self.unitTitles[typicalUnit] else { return "\(kcal) kcal · 100 g" }
        
        return "\(kcal) kcal · 1 \(unit) (\(grams) g)"
        
    }
    
    // Libellés français des unités de portion (table food_units)
    private static let unitTitles = [
        "piece": "pièce",
        "serving": "portion",
        "slice": "tranche",
        "bowl": "bol",
        "glass": "verre",
        "cup": "tasse",
        "tablespoon": "c. à soupe",
        "teaspoon": "c. à café"
    ]
    
}
