// Erreurs de la couche réseau : le détail sert au développeur, l'utilisateur ne voit qu'un message clair.

import Foundation

enum APIError: Error {
    
    // L'URL n'a pas pu être construite (path ou query params invalides)
    case invalidURL
    
    // Le serveur n'a pas renvoyé de réponse HTTP exploitable
    case invalidResponse
    
    // L'API ne répond pas (arrêtée, pas de réseau, délai dépassé)
    case unreachable
    
    // Statut HTTP hors 200..<300 (401, 404…), sans message de l'API
    case badStatus(Int)
    
    // Refus de l'API avec un message prévu pour l'utilisateur (400 qui nomme le champ, 401 identifiants invalides, 409 e-mail déjà utilisé)
    case rejected(Int, String)
    
    // Calcul automatique refusé : profil incomplet, avec les champs à compléter (missingFields, ADR-0021)
    case incompleteProfile([ProfileField], String)
    
    // Le JSON ne correspond pas au DTO attendu
    case decoding(Error)
    
    // La route login n'a pas renvoyé de token lisible
    case invalidToken
    
    // Le Keychain n'a pas pu être lu pendant un refus de l'API : la session ne peut pas être vérifiée
    // (jamais levée : porte seulement le message de l'écran de connexion)
    case sessionUnreadable
    
}

extension APIError {
    
    // Message affiché à l'utilisateur : générique, sans détail technique
    var message: String {
        
        switch self {
            
        case .badStatus(401) : "Ta session a expiré. Reconnecte-toi."
        case .rejected(_, let reason) : reason
        case .incompleteProfile(_, let reason) : reason
        case .unreachable : "Une erreur est survenue. Vérifie ta connexion et réessaie."
        case .sessionUnreadable : "Ta session n'a pas pu être vérifiée. Vérifie ta connexion et reconnecte-toi."
        default : "Une erreur est survenue. Réessaie plus tard."
            
        }
        
    }
    
}
