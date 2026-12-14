// Historique des séances : liste filtrée et triée, résumé de la période, semaine du jour de référence et types déjà enregistrés.

import Vapor

// Nombre de séances et minutes
struct ActivityTotalDTO: Content, Equatable {
    
    var sessions: Int
    var minutes: Int
    
}

// Minutes d'un jour de la semaine (jour au format AAAA-MM-JJ, dans le fuseau de l'iPhone)
struct ActivityDayMinutesDTO: Content, Equatable {
    
    var date: String
    var minutes: Int
    
}

// Objectifs hebdomadaires du profil (F10)
struct WeekGoalDTO: Content, Equatable {
    
    var sessions: Int?
    var activeMinutes: Int?
    
}

// Semaine du jour de référence (carte du haut), sans les filtres
struct ActivityWeekDTO: Content {
    
    // Lundi de la semaine au format AAAA-MM-JJ
    var start: String
    // Du lundi au dimanche
    var days: [ActivityDayMinutesDTO]
    var total: ActivityTotalDTO
    var goal: WeekGoalDTO?
    
}

struct ActivityHistoryResponseDTO: Content {
    
    // Séances de la période qui passent les filtres, dans l'ordre demandé
    var activities: [ActivityResponseDTO]
    // Séances et minutes de cette liste
    var summary: ActivityTotalDTO
    var week: ActivityWeekDTO
    // Types des séances déjà enregistrées par l'utilisateur, sans doublon (puces de filtre)
    var usedTypes: [ActivityTypeResponseDTO]
    
}

extension Goal {
    
    // Rien à montrer sans objectif hebdomadaire
    func toWeekDTO() -> WeekGoalDTO? {
        
        weeklySessions == nil && weeklyActiveMinutes == nil ? nil : WeekGoalDTO(sessions: weeklySessions, activeMinutes: weeklyActiveMinutes)
        
    }
    
}
