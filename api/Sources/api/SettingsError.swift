// Erreur de démarrage de l'API : nomme le réglage manquant, jamais sa valeur.

import Foundation

enum SettingsError : Error, Equatable {
    
    case missing(String)
    
}

extension SettingsError : CustomStringConvertible {
    
    var description: String {
        
        switch self {
            
        case .missing(let key) : "Réglage manquant : \(key). Ajoute-le dans api/.env (modèle : api/.env.example)."
            
        }
        
    }
    
}
