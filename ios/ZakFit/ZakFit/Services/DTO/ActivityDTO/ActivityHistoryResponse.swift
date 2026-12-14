// Historique des séances renvoyé par l'API : liste filtrée et triée, résumé, semaine du jour de référence, types déjà enregistrés.

import Foundation

// Nombre de séances et minutes
struct ActivityTotal: Decodable, Equatable {
    
    let sessions: Int
    let minutes: Int
    
    static let zero = ActivityTotal(sessions: 0, minutes: 0)
    
}

// Minutes d'un jour de la semaine (AAAA-MM-JJ, jour de l'iPhone)
struct ActivityDayMinutes: Decodable, Equatable {
    
    let date: String
    let minutes: Int
    
}

// Objectifs hebdomadaires du profil
struct WeekGoal: Decodable, Equatable {
    
    let sessions: Int?
    let activeMinutes: Int?
    
}

// Semaine du jour de référence (carte du haut), sans les filtres
struct ActivityWeek: Decodable, Equatable {
    
    // Lundi au format AAAA-MM-JJ
    let start: String
    // Du lundi au dimanche
    let days: [ActivityDayMinutes]
    let total: ActivityTotal
    let goal: WeekGoal?
    
}

struct ActivityHistoryResponse: Decodable, Equatable {
    
    let activities: [ActivityResponse]
    let summary: ActivityTotal
    let week: ActivityWeek
    // Types des séances déjà enregistrées (puces de filtre)
    let usedTypes: [ActivityTypeResponse]
    
}
