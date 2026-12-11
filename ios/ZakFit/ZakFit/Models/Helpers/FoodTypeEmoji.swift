// Emoji de chaque famille d'aliments (ADR-0012 : un emoji par famille, choisi dans l'app).

import Foundation

enum FoodTypeEmoji {
    
    private static let emojis: [String: String] = [
        "fruits": "🍎",
        "vegetables": "🥦",
        "legumes": "🫘",
        "nuts_and_seeds": "🥜",
        "potatoes": "🥔",
        "bread": "🥖",
        "pastries": "🥐",
        "grains_and_pasta": "🌾",
        "breakfast_cereals": "🥣",
        "meat": "🥩",
        "poultry": "🍗",
        "deli_meats": "🥓",
        "fish_and_seafood": "🐟",
        "eggs": "🥚",
        "plant_based_proteins": "🌱",
        "dairy": "🥛",
        "cheese": "🧀",
        "fats_and_oils": "🫒",
        "sweets": "🍫",
        "desserts": "🍮",
        "beverages": "🥤",
        "prepared_dishes": "🍲",
        "sauces_and_condiments": "🫙",
        "other": "🍽️"
    ]
    
    //Emoji de la famille ; une famille inconnue prend l'assiette
    static func emoji(for foodType: String) -> String {
        
        emojis[foodType] ?? "🍽️"
        
    }
    
}
