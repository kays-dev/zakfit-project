// Erreur de démarrage de l'API : nomme le réglage manquant ou vide, jamais sa valeur.

import Foundation

enum SettingsError : Error, Equatable {
    
    case missing(String)
    case empty(String)
    
}

extension SettingsError : CustomStringConvertible {
    
    var description: String {
        
        switch self {
            
        case .missing(let key) : "Réglage manquant : \(key). Ajoute-le dans api/.env (modèle : api/.env.example)."
        case .empty(let key) : "Réglage vide : \(key). Donne-lui une valeur dans api/.env."
            
        }
        
    }
    
}
