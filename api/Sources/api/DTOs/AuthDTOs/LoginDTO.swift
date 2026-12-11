// Données envoyées par la connexion : e-mail et mot de passe.

import Vapor

struct LoginDTO: Content {
    
    var email: String
    var password: String
    
    // Même règle que l'inscription : e-mail comparé en minuscules
    var normalizedEmail: String {
        
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
    }
    
    // Un seul message générique, même si les deux champs sont vides (Validatable joindrait deux messages)
    func validate() throws {
        
        guard !normalizedEmail.isEmpty, !password.isEmpty else {
            
            throw UserError.missingCredentials
            
        }
        
    }
    
}
