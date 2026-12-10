// Secrets de l'API lus dans l'environnement (fichier api/.env).

import Vapor

enum Secrets {
    
    // Clé de signature des jetons JWT (JWT_SECRET) : sa présence est vérifiée au démarrage par Settings
    static let jwt: String = {
        
        guard let key = Environment.get("JWT_SECRET"), !key.isEmpty else {
            
            fatalError("La variable d'environnement JWT_SECRET est manquante ou vide.")
            
        }
        
        return key
        
    }()
    
}
