// Données envoyées par « Ajouter un aliment » : type de repas, jour de l'iPhone, mesure de l'aliment, quantité (jamais l'utilisateur : c'est celui du jeton).

import Vapor

struct AddMealItemDTO: Content {
    
    var mealType: String
    // Jour de l'iPhone au format AAAA-MM-JJ (ADR-0010)
    var day: String
    var foodMeasureId: UUID
    var quantity: Double
    
    // Quantité de la base : DECIMAL(6,1), strictement positive
    static let maxQuantity = 99_999.9
    
    // Bornes du dictionnaire ; un seul message générique pour toute saisie invalide (CDC 3.1)
    func validate() throws -> Date {
        
        guard quantity > 0, quantity <= Self.maxQuantity, let date = try? GoalDay.day(from: day) else {
            
            throw MealError.invalidData
            
        }
        
        return date
        
    }
    
}
