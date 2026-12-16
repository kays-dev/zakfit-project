// Historique d'une période (GET /main/me/history) : un élément par jour, jours vides compris, avec l'objectif de ce jour-là.

import Foundation

struct HistoryResponse: Decodable {
    
    // Minutes et séances d'un type de sport ce jour-là
    struct TypeTotal: Decodable, Equatable {
        
        let id: UUID
        // Clé anglaise de l'API (« running »)
        let name: String
        let minutes: Int
        let sessions: Int
        
    }
    
    struct Day: Decodable {
        
        // Jour de l'iPhone (AAAA-MM-JJ)
        let date: String
        let consumed: Nutrients
        // Repas avec au moins un aliment
        let meals: Int
        let burnedKcal: Int
        let minutes: Int
        let sessions: Int
        let types: [TypeTotal]
        let goal: SummaryResponse.Goal?
        
    }
    
    let days: [Day]
    
}
