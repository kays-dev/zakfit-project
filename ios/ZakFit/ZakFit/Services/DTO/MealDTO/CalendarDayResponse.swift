// Jour noté du calendrier : repas saisis (point vert), activité (point violet).

import Foundation

struct CalendarDayResponse: Decodable, Equatable {
    
    // Jour de l'iPhone au format AAAA-MM-JJ
    let date: String
    let hasMeals: Bool
    let hasActivity: Bool
    
}
