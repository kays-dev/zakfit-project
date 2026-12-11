// Erreurs de la couche réseau : le détail sert au développeur, l'utilisateur ne voit qu'un message clair.

import Foundation

enum APIError: Error {
    
    // L'URL n'a pas pu être construite (path ou query params invalides)
    case invalidURL
    
    // Le serveur n'a pas renvoyé de réponse HTTP exploitable
    case invalidResponse
    
    // L'API ne répond pas (arrêtée, pas de réseau, délai dépassé)
    case unreachable
    
    // Statut HTTP hors 200..<300 (401, 404, 409…)
    case badStatus(Int)
    
    // Le JSON ne correspond pas au DTO attendu
    case decoding(Error)
    
    // La route login n'a pas renvoyé de token lisible
    case invalidToken
    
}

extension APIError {
    
    // Message affiché à l'utilisateur : générique, sans détail technique
    var message: String {
        
        switch self {
            
        case .badStatus(401) : "Ta session a expiré. Reconnecte-toi."
        case .unreachable : "Une erreur est survenue. Vérifie ta connexion et réessaie."
        default : "Une erreur est survenue. Réessaie plus tard."
            
        }
        
    }
    
}
