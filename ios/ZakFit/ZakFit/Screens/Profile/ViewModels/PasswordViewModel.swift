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
    private(set) var failureMessage: String?
    private(set) var confirmationMessage: String?
    
    // MARK: - Données
    var currentPassword = ""
    var newPassword = ""
    var confirmation = ""
    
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
        failureMessage = nil
        confirmationMessage = nil
        
        defer { isLoading = false }
        
        do {
            
            try await service.changePassword(ChangePasswordRequest(currentPassword: currentPassword, newPassword: newPassword))
            clearFields()
            confirmationMessage = "Mot de passe changé."
            
        } catch let error as APIError {
            
            failureMessage = error.message
            clearFields()
            
        } catch {
            
            failureMessage = APIError.invalidResponse.message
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
        case .confirmation : return !confirmation.isEmpty && confirmation == newPassword ? nil : "Les deux mots de passe ne correspondent pas."
            
        }
        
    }
    
    private func clearFields() {
        
        currentPassword = ""
        newPassword = ""
        confirmation = ""
        touchedFields = []
        
    }
    
}
