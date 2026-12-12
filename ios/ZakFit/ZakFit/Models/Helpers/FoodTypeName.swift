// Libellés français des familles d'aliments (l'API renvoie la clé anglaise de la table food_types).

import Foundation

enum FoodTypeName {
    
    private static let titles: [String: String] = [
        "fruits": "Fruits",
        "vegetables": "Légumes",
        "legumes": "Légumineuses",
        "nuts_and_seeds": "Fruits à coque et graines",
        "potatoes": "Pommes de terre",
        "bread": "Pains",
        "pastries": "Viennoiseries",
        "grains_and_pasta": "Céréales et pâtes",
        "breakfast_cereals": "Céréales du petit-déjeuner",
        "meat": "Viandes",
        "poultry": "Volailles",
        "deli_meats": "Charcuterie",
        "fish_and_seafood": "Poissons et fruits de mer",
        "eggs": "Œufs",
        "plant_based_proteins": "Protéines végétales",
        "dairy": "Produits laitiers",
        "cheese": "Fromages",
        "fats_and_oils": "Matières grasses",
        "sweets": "Produits sucrés",
        "desserts": "Desserts",
        "beverages": "Boissons",
        "prepared_dishes": "Plats préparés",
        "sauces_and_condiments": "Sauces et condiments",
        "other": "Autres"
    ]
    
    //Libellé de la famille ; une famille inconnue prend « Autres »
    static func title(for foodType: String) -> String {
        
        titles[foodType] ?? "Autres"
        
    }
    
}
