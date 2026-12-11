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
    
    // Emoji de la famille
    var emoji: String {
        
        FoodTypeEmoji.emoji(for: foodType)
        
    }
    
    // « 54 kcal / 100 g »
    var kcalText: String {
        
        "\(Int(kcal100g.rounded())) kcal / 100 g"
        
    }
    
}
