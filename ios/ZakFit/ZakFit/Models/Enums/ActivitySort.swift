// Ordre de la liste des séances (menu de tri de l'écran Activités) ; clé de l'API.

import Foundation

enum ActivitySort: String, CaseIterable, Identifiable {
    
    case dateDesc = "date_desc"
    case dateAsc = "date_asc"
    case type
    case duration
    
    var id: Self { self }
    
    var title: String {
        
        switch self {
        
        case .dateDesc : "Plus récentes"
        case .dateAsc : "Plus anciennes"
        case .type : "Par type"
        case .duration : "Par durée"
            
        }
        
    }
    
}
