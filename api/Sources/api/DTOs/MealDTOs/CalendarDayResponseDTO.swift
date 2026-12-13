// Jour noté du calendrier de l'écran Repas : repas saisis (point vert), activité (point violet).

import Vapor

struct CalendarDayResponseDTO: Content {
    
    // Jour de l'iPhone au format AAAA-MM-JJ
    var date: String
    var hasMeals: Bool
    var hasActivity: Bool
    
}
