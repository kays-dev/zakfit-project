// Connexion : saisie de l'e-mail et du mot de passe, contrôle en direct, envoi unique, message en cas d'échec.

import Foundation
import Observation

@MainActor
@Observable
final class LogInViewModel {
    
    // Champs contrôlés en direct (message sous le champ quand on le quitte)
    enum Field: Hashable {
        
        case email, password
        
    }
    
    // Encadré d'erreur : un titre et ce qu'il faut faire
    struct Failure: Equatable {
        
        let title: String
        let message: String
        
    }
    
    // MARK: - État
    private(set) var touchedFields: Set<Field> = []
    private(set) var isLoading = false
    private(set) var failure: Failure?
    
    // MARK: - Données
    var email = ""
    var password = ""
    
    private let sessionStore: SessionStore
    
    init(sessionStore: SessionStore) {
        
        self.sessionStore = sessionStore
        
    }
    
    // MARK: - Sortie pour affichage
    
    //Message sous un champ : seulement une fois le champ quitté, et s'il est faux
    func error(for field: Field) -> String? {
        
        guard touchedFields.contains(field) else { return nil }
        
        return validationMessage(for: field)
        
    }
    
    func isValid(_ field: Field) -> Bool {
        
        validationMessage(for: field) == nil
        
    }
    
    // Bouton désactivé si la saisie est incomplète, ou pendant l'envoi (pas de double envoi)
    var canSubmit: Bool {
        
        !isLoading && isValid(.email) && isValid(.password)
        
    }
    
    // Session expirée ou illisible : titre et message transmis par la session
    var sessionTitle: String {
        
        sessionStore.endReason == .unreadable ? "Session fermée" : "Session expirée"
        
    }
    
    var sessionMessage: String? {
        
        sessionStore.errorMessage
        
    }
    
    // MARK: - Intentions
    
    func leave(_ field: Field) {
        
        touchedFields.insert(field)
        
    }
    
    //Se connecter : en cas d'échec, l'e-mail est gardé et le mot de passe vidé
    func submit() async {
        
        guard canSubmit else { return }
        
        isLoading = true
        failure = nil
        
        defer { isLoading = false }
        
        do {
            
            try await sessionStore.login(email: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password)
            
        } catch APIError.rejected(401, _) {
            
            failure = Failure(title: "Identifiants invalides", message: "Vérifie ton e-mail et ton mot de passe.")
            password = ""
            touchedFields.remove(.password)
            
        } catch let error as APIError {
            
            failure = Failure(title: "Connexion impossible", message: error.message)
            
        } catch {
            
            failure = Failure(title: "Connexion impossible", message: APIError.invalidResponse.message)
            
        }
        
    }
    
}

extension LogInViewModel {
    
    // MARK: - Aides
    
    //Règle de chaque champ (nil = correct)
    private func validationMessage(for field: Field) -> String? {
        
        switch field {
            
        case .email : return email.wholeMatch(of: /\s*[^@\s]+@[^@\s]+\.[^@\s]+\s*/) != nil ? nil : "Indique une adresse e-mail valide."
        case .password : return password.isEmpty ? "Indique ton mot de passe." : nil
            
        }
        
    }
    
}
