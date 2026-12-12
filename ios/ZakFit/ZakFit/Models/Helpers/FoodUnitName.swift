// Libellés français des unités (l'API renvoie la clé anglaise de la table food_units), au singulier et au pluriel.

import Foundation

enum FoodUnitName {
    
    private static let titles: [String: (one: String, many: String)] = [
        "g": ("g", "g"),
        "100_g": ("100 g", "100 g"),
        "piece": ("pièce", "pièces"),
        "serving": ("portion", "portions"),
        "slice": ("tranche", "tranches"),
        "bowl": ("bol", "bols"),
        "glass": ("verre", "verres"),
        "cup": ("tasse", "tasses"),
        "pot": ("pot", "pots"),
        "handful": ("poignée", "poignées"),
        "tablespoon": ("c. à soupe", "c. à soupe"),
        "teaspoon": ("c. à café", "c. à café"),
        "ml": ("ml", "ml"),
        "cl": ("cl", "cl")
    ]
    
    //Libellé de l'unité, accordé à la quantité ; une unité inconnue garde sa clé
    static func title(for unit: String, quantity: Double = 1) -> String {
        
        guard let title = titles[unit] else { return unit }
        
        return quantity > 1 ? title.many : title.one
        
    }
    
}
