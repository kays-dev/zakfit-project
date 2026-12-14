// Période de l'historique des séances autour d'un jour de référence (sélecteur de la modale « Choisir une période ») ; clé anglaise de l'API.

import Foundation

enum ActivityPeriod: String, CaseIterable, Identifiable {
    
    case day
    case week
    case month
    
    var id: Self { self }
    
    var title: String {
        
        switch self {
        
        case .day : "Jour"
        case .week : "Semaine"
        case .month : "Mois"
            
        }
        
    }
    
    // Unité du calendrier qui borne la période (semaine du lundi au dimanche avec le calendrier de l'écran)
    var component: Calendar.Component {
        
        switch self {
        
        case .day : .day
        case .week : .weekOfYear
        case .month : .month
            
        }
        
    }
    
}
