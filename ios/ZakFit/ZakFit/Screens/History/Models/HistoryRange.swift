// Segments du sélecteur de période de l'Historique : semaine ou mois en cours.

import Foundation

enum HistoryRange: CaseIterable, Identifiable {
    
    case week
    case month
        
    var id: Self { self }
    
    var title: String {
        
        switch self {
            
        case .week : "Semaine"
        case .month : "Mois"
            
        }
        
    }
    
    // Unité du calendrier qui borne la période (semaine du lundi au dimanche avec le calendrier de l'écran)
    var component: Calendar.Component {
        
        switch self {
            
        case .week : .weekOfYear
        case .month : .month
            
        }
        
    }
    
}
