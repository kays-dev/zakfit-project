// Données envoyées par la section « Modifier le mot de passe » de la vue Compte.

import Vapor

struct ChangePasswordDTO: Content, Validatable {
    
    var currentPassword: String
    var newPassword: String
    
    // Chaque message nomme le champ à corriger
    static func validations(_ validations: inout Validations) {
        
        validations.add("currentPassword", as: String.self, is: !.empty, customFailureDescription: "Mot de passe actuel obligatoire")
        validations.add("newPassword", as: String.self, is: .count(8...), customFailureDescription: "Nouveau mot de passe de 8 caractères au minimum")
        
    }
    
}
