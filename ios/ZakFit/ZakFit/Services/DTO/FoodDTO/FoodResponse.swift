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
    // Unités prévues pour l'aliment (fiche : choix de la quantité)
    let measures: [FoodMeasureResponse]
    
    // Emoji de la famille
    var emoji: String {
        
        FoodTypeEmoji.emoji(for: foodType)
        
    }
    
    // Sous le nom (maquettes) : les kcal d'une portion type, « 77 kcal · 1 pièce (55 g) », sinon « 140 kcal · 100 g »
    var kcalText: String {
        
        let kcal = Int((kcal100g * typicalGrams / 100).rounded())
        let grams = Int(typicalGrams.rounded())
        
        guard typicalUnit != "100_g" else { return "\(kcal) kcal · 100 g" }
        
        return "\(kcal) kcal · 1 \(FoodUnitName.title(for: typicalUnit)) (\(grams) g)"
        
    }
    
    // Fiche : « 134 kcal pour 100 g · Œufs »
    var per100gText: String {
        
        "\(Int(kcal100g.rounded())) kcal pour 100 g · \(FoodTypeName.title(for: foodType))"
        
    }
    
    //Apport d'un poids en grammes : valeur pour 100 g × grammes / 100
    func nutrients(forGrams grams: Double) -> Nutrients {
        
        Nutrients(kcal: kcal100g * grams / 100, protein: protein100g * grams / 100, carbs: carbs100g * grams / 100, fat: fat100g * grams / 100)
        
    }
    
}
