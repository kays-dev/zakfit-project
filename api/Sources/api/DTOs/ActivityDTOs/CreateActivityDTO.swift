// Données envoyées par « Ajouter une activité » : type, date, durée, calories facultatives (jamais l'utilisateur : c'est celui du jeton).

import Vapor

struct CreateActivityDTO: Content {
    
    var activityTypeId: UUID
    var performedAt: Date
    var durationMin: Int
    var burnedCalories: Int?
    
    // Bornes du dictionnaire ; un seul message générique pour toute saisie invalide (CDC 2.1)
    func validate() throws {
        
        // Une minute de marge pour l'horloge de l'iPhone
        guard (1...1440).contains(durationMin),
              burnedCalories.map({ (0...5000).contains($0) }) ?? true,
              performedAt <= Date().addingTimeInterval(60) else {
            
            throw ActivityError.invalidData
            
        }
        
    }
    
}
