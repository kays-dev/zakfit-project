// Libellés français des types de sport (l'API renvoie la clé anglaise de la table activity_types).

import Foundation

enum ActivityTypeName {
    
    private static let titles: [String: String] = [
        "walking": "Marche",
        "nordic_walking": "Marche nordique",
        "hiking": "Randonnée",
        "running": "Course à pied",
        "cycling": "Vélo",
        "indoor_cycling": "Vélo d'appartement",
        "swimming": "Natation",
        "water_aerobics": "Aquagym",
        "rowing": "Aviron",
        "elliptical": "Vélo elliptique",
        "jump_rope": "Corde à sauter",
        "strength_training": "Musculation",
        "functional_training": "Entraînement fonctionnel",
        "hiit": "HIIT",
        "pilates": "Pilates",
        "yoga": "Yoga",
        "stretching": "Étirements",
        "dancing": "Danse",
        "boxing": "Boxe",
        "martial_arts": "Arts martiaux",
        "climbing": "Escalade",
        "football": "Football",
        "basketball": "Basket",
        "volleyball": "Volley",
        "handball": "Handball",
        "rugby": "Rugby",
        "tennis": "Tennis",
        "padel": "Padel",
        "badminton": "Badminton",
        "table_tennis": "Tennis de table",
        "skiing": "Ski",
        "skating": "Patin",
        "horse_riding": "Équitation",
        "golf": "Golf"
    ]
    
    //Libellé français ; une clé inconnue s'affiche telle quelle, avec des espaces
    static func title(for name: String) -> String {
        
        titles[name] ?? name.replacingOccurrences(of: "_", with: " ").capitalized
        
    }
    
}
