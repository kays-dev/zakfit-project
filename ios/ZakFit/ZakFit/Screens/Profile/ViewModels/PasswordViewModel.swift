// Modifier le mot de passe (vue Compte) : mot de passe actuel, nouveau et confirmation, contrôle en direct, envoi unique.

import Foundation
import Observation

@MainActor
@Observable
final class PasswordViewModel {
    
    // Champs contrôlés en direct (message sous le champ quand on le quitte)
    enum Field: Hashable, CaseIterable {
        
        case current, new, confirmation
        
    }
    
    // MARK: - État
    private(set) var touchedFields: Set<Field> = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private(set) var confirmationMessage: String?
    
    // MARK: - Données
    // Une nouvelle saisie efface la confirmation précédente
    var currentPassword = "" { didSet { clearConfirmation(oldValue, currentPassword) } }
    var newPassword = "" { didSet { clearConfirmation(oldValue, newPassword) } }
    var confirmation = "" { didSet { clearConfirmation(oldValue, confirmation) } }
    
    private let service: any ProfileServicing
    
    init(service: any ProfileServicing) {
        
        self.service = service
        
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
        
        !isLoading && Field.allCases.allSatisfy(isValid)
        
    }
    
    // MARK: - Intentions
    
    func leave(_ field: Field) {
        
        touchedFields.insert(field)
        
    }
    
    //Changer le mot de passe : en cas de succès ou de refus, les champs sont vidés ; la session reste ouverte
    func submit() async {
        
        guard canSubmit else { return }
        
        isLoading = true
        errorMessage = nil
        confirmationMessage = nil
        
        defer { isLoading = false }
        
        do {
            
            try await service.changePassword(ChangePasswordRequest(currentPassword: currentPassword, newPassword: newPassword))
            clearFields()
            confirmationMessage = "Mot de passe changé."
            
        } catch let error as APIError {
            
            errorMessage = error.message
            clearFields()
            
        } catch {
            
            errorMessage = APIError.invalidResponse.message
            clearFields()
            
        }
        
    }
    
}

extension PasswordViewModel {
    
    // MARK: - Aides
    
    //Règle de chaque champ (nil = correct)
    private func validationMessage(for field: Field) -> String? {
        
        switch field {
            
        case .current : return currentPassword.isEmpty ? "Indique ton mot de passe actuel." : nil
        case .new : return newPassword.count >= 8 ? nil : "8 caractères au minimum."
        case .confirmation :
            if confirmation.isEmpty { return "Confirme ton mot de passe." }
            return confirmation == newPassword ? nil : "Les deux mots de passe sont différents."
            
        }
        
    }
    
    // Saisie de l'utilisateur (pas le vidage des champs) : la confirmation disparaît
    private func clearConfirmation(_ oldValue: String, _ newValue: String) {
        
        if !newValue.isEmpty, newValue != oldValue { confirmationMessage = nil }
        
    }
    
    private func clearFields() {
        
        currentPassword = ""
        newPassword = ""
        confirmation = ""
        touchedFields = []
        
    }
    
}
