// Tests de la story ios-change-password (F08) : contrôle en direct, changement réussi, mot de passe actuel faux, envoi unique, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F08 · ios-change-password : modifier le mot de passe", .serialized)
    struct IosChangePasswordTests {
        
        @Test("Un nouveau mot de passe trop court ou une confirmation différente s'affichent sous le champ quitté et désactivent le bouton")
        func testLiveValidationDisablesButton() {
            
            // Arrange : préparer
            let viewModel = PasswordViewModel(service: StubProfileService())
            viewModel.currentPassword = "MotDePasse2026"
            viewModel.newPassword = "court"
            viewModel.confirmation = "autre"
            
            // Act : agir
            viewModel.leave(.new)
            viewModel.leave(.confirmation)
            
            // Assert : vérifier
            #expect(viewModel.error(for: .new) == "8 caractères au minimum.")
            #expect(viewModel.error(for: .confirmation) == "Les deux mots de passe sont différents.")
            #expect(!viewModel.canSubmit)
            
        }
        
        @Test("Un changement réussi envoie l'actuel et le nouveau, affiche la confirmation et vide les champs")
        func testSuccessfulChangeConfirmsAndClears() async {
            
            // Arrange : préparer
            let service = StubProfileService()
            let viewModel = PasswordViewModel(service: service)
            fill(viewModel)
            
            // Act : agir
            await viewModel.submit()
            
            // Assert : vérifier
            #expect(service.passwordCalls == [ChangePasswordRequest(currentPassword: "MotDePasse2026", newPassword: "NouveauSecret2026")])
            #expect(viewModel.confirmationMessage == "Mot de passe changé.")
            #expect(viewModel.currentPassword.isEmpty && viewModel.newPassword.isEmpty && viewModel.confirmation.isEmpty)
            
        }
        
        @Test("Un mot de passe actuel faux affiche le message générique de l'API et vide les champs")
        func testWrongCurrentPasswordShowsMessage() async {
            
            // Arrange : préparer
            let service = StubProfileService()
            service.passwordError = APIError.rejected(400, "Mot de passe actuel incorrect.")
            let viewModel = PasswordViewModel(service: service)
            fill(viewModel)
            
            // Act : agir
            await viewModel.submit()
            
            // Assert : vérifier
            #expect(viewModel.errorMessage == "Mot de passe actuel incorrect.")
            #expect(viewModel.confirmationMessage == nil)
            #expect(viewModel.currentPassword.isEmpty && viewModel.newPassword.isEmpty && viewModel.confirmation.isEmpty)
            #expect(viewModel.error(for: .current) == nil)
            
        }
        
        @Test("Une saisie incomplète n'envoie rien")
        func testIncompleteInputSendsNothing() async {
            
            // Arrange : préparer
            // Pas de mot de passe actuel
            let service = StubProfileService()
            let viewModel = PasswordViewModel(service: service)
            viewModel.newPassword = "NouveauSecret2026"
            viewModel.confirmation = "NouveauSecret2026"
            
            // Act : agir
            await viewModel.submit()
            
            // Assert : vérifier
            #expect(service.passwordCalls.isEmpty)
            #expect(!viewModel.canSubmit)
            
        }
        
        @Test("Une session expirée au changement ramène à la connexion (jeton effacé)")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service du profil sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = PasswordViewModel(service: ProfileService(apiClient: client))
            fill(viewModel)
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            // Act : agir
            await viewModel.submit()
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // PUT /main/me/password avec le jeton, puis retour à la connexion
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.httpMethod == "PUT" && request.url?.path == "/main/me/password")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
    }
}

extension NetworkTests.IosChangePasswordTests {
    
    // MARK: - Aides
    
    private func fill(_ viewModel: PasswordViewModel) {
        
        viewModel.currentPassword = "MotDePasse2026"
        viewModel.newPassword = "NouveauSecret2026"
        viewModel.confirmation = "NouveauSecret2026"
        
    }
    
}
