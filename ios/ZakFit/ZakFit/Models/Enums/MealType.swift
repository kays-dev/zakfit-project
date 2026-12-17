// Type de repas (même clé que l'API), avec ses libellés ; le repas proposé suit l'heure, sans jamais être imposé (ADR-0010).

import Foundation

enum MealType : String, Codable, CaseIterable, Identifiable {
    
    case breakfast = "breakfast"
    case lunch = "lunch"
    case dinner = "dinner"
    case snack = "snack"
        
    var id: String { rawValue }
    
    // Puces de la fiche et étiquette du cadre (maquettes)
    var title: String {
        
        switch self {
            
        case .breakfast : "Petit-déj."
        case .lunch : "Déjeuner"
        case .dinner : "Dîner"
        case .snack : "Collation"
            
        }
        
    }
    
    // Titre d'une carte de l'écran Repas (maquettes)
    var name: String {
        
        switch self {
            
        case .breakfast : "Petit-déjeuner"
        case .lunch : "Déjeuner"
        case .dinner : "Dîner"
        case .snack : "Collation"
            
        }
        
    }
    
    // Icône du repas (maquettes : cartes de repas, étiquette du cadre)
    var icon: AppImage.Icon {
        
        switch self {
            
        case .breakfast : .sunrise
        case .lunch : .sun
        case .dinner : .moonStar
        case .snack : .cookie
            
        }
        
    }
    
    // « Les 2 aliments du déjeuner seront supprimés. »
    var complement: String {
        
        switch self {
            
        case .breakfast : "du petit-déjeuner"
        case .lunch : "du déjeuner"
        case .dinner : "du dîner"
        case .snack : "de la collation"
            
        }
        
    }
    
    // « Ajouter au déjeuner », « … ajouté à la collation »
    var destination: String {
        
        switch self {
            
        case .breakfast : "au petit-déjeuner"
        case .lunch : "au déjeuner"
        case .dinner : "au dîner"
        case .snack : "à la collation"
            
        }
        
    }
    
    //Repas proposé selon l'heure de l'iPhone : avant 10 h, 10–15 h, 15–18 h, après 18 h
    static func suggested(at date: Date = Date(), calendar: Calendar = .current) -> MealType {
        
        switch calendar.component(.hour, from: date) {
            
        case ..<10 : .breakfast
        case ..<15 : .lunch
        case ..<18 : .snack
        default : .dinner
            
        }
        
    }
    
}
