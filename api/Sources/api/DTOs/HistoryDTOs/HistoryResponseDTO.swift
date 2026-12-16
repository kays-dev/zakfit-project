// Historique d'une période : un élément par jour, jours vides compris (à zéro), avec l'objectif de ce jour-là.

import Vapor

// Minutes et séances d'un type de sport ce jour-là
struct HistoryTypeDTO: Content, Equatable {
    
    var id: UUID
    var name: String
    var minutes: Int
    var sessions: Int
    
}

struct HistoryDayDTO: Content {
    
    // Jour de l'iPhone (AAAA-MM-JJ)
    var date: String
    // Repas du jour (seuls les repas avec au moins un aliment comptent)
    var consumed: NutrientsDTO
    var meals: Int
    // Séances du jour : une séance sans calories compte dans les minutes, pas dans les kcal
    var burnedKcal: Int
    var minutes: Int
    var sessions: Int
    // Par type, du plus long au plus court
    var types: [HistoryTypeDTO]
    // Dernier objectif commencé ce jour-là ou avant ; absent sans objectif
    var goal: SummaryGoalDTO?
    
}

struct HistoryResponseDTO: Content {
    
    var days: [HistoryDayDTO]
    
}
