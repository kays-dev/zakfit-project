// Part de l'anneau « Séances par type » : un type de sport, ses minutes et ses séances (du plus long au plus court).

import Foundation

struct TypeSlice: Identifiable, Equatable {
    
    // Clé anglaise de l'API (« running »)
    let name: String
    let title: String
    let minutes: Int
    let sessions: Int
    
    var id: String { name }
    
}
