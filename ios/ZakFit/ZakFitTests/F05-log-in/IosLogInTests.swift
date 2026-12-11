// Tests de la story ios-log-in (F05) : contrôle en direct, identifiants invalides, envoi unique, connexion réussie, 401 sans jeton.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F05 · ios-log-in : écran de connexion", .serialized)
    struct IosLogInTests {
    
        @Test("Un e-mail mal formé ou un mot de passe vide s'affichent sous le champ quitté et désactivent « Se connecter »")
        func testLiveValidationDisablesButton() {
        
            // Arrange : préparer
            let viewModel = LogInViewModel(sessionStore: makeSession(StubAuthService()))
            viewModel.email = "kayla@zakfit"
        
            // Act : agir
            // Quitter les deux champs
            viewModel.leave(.email)
            viewModel.leave(.password)
        
            // Assert : vérifier
            // Deux messages, bouton désactivé
            #expect(viewModel.error(for: .email) == "Indique une adresse e-mail valide.")
            #expect(viewModel.error(for: .password) == "Indique ton mot de passe.")
            #expect(!viewModel.canSubmit)
        
            // Act : agir
            viewModel.email = "kayla@zakfit.app"
            viewModel.password = "MotDePasse2026"
        
            // Assert : vérifier
            #expect(viewModel.canSubmit)
        
        }
    
        @Test("Des identifiants faux affichent « Identifiants invalides », gardent l'e-mail et vident le mot de passe")
        func testInvalidCredentialsKeepEmailAndClearPassword() async {
        
            // Arrange : préparer
            // L'API refuse les identifiants (401)
            let auth = StubAuthService(error: APIError.rejected(401, "Identifiants invalides."))
            let session = makeSession(auth)
            let viewModel = LogInViewModel(sessionStore: session)
            viewModel.email = "kayla@zakfit.app"
            viewModel.password = "MauvaisMotDePasse"
        
            // Act : agir
            await viewModel.submit()
        
            // Assert : vérifier
            #expect(viewModel.failure?.title == "Identifiants invalides")
            #expect(viewModel.email == "kayla@zakfit.app")
            #expect(viewModel.password.isEmpty)
            #expect(!session.isLoggedIn)
        
        }
    
        @Test("Pendant l'envoi, le bouton est bloqué : deux touchers n'envoient qu'une connexion")
        func testSubmitIsSentOnlyOnce() async {
        
            // Arrange : préparer
            // Un réseau lent
            let auth = StubAuthService()
            auth.loginDelay = .milliseconds(200)
            let viewModel = LogInViewModel(sessionStore: makeSession(auth))
            viewModel.email = "kayla@zakfit.app"
            viewModel.password = "MotDePasse2026"
        
            // Act : agir
            // Toucher deux fois de suite
            let first = Task { await viewModel.submit() }
            while !viewModel.isLoading { await Task.yield() }
            #expect(viewModel.isLoading)
            #expect(!viewModel.canSubmit)
            await viewModel.submit()
            await first.value
        
            // Assert : vérifier
            // Une seule connexion envoyée
            #expect(auth.loginCalls == 1)
        
        }
    
        @Test("Des identifiants corrects gardent le jeton et ouvrent la session")
        func testSuccessfulLoginOpensSession() async {
        
            // Arrange : préparer
            let auth = StubAuthService()
            let session = makeSession(auth)
            let viewModel = LogInViewModel(sessionStore: session)
            viewModel.email = "kayla@zakfit.app"
            viewModel.password = "MotDePasse2026"
        
            // Act : agir
            await viewModel.submit()
        
            // Assert : vérifier
            #expect(session.isLoggedIn)
            #expect(auth.tokens.token == "jeton-connexion")
            #expect(viewModel.failure == nil)
        
        }
    
        @Test("Un 401 sur la route publique de connexion garde son message et n'expire pas la session, même si un ancien jeton traîne")
        func testUnauthorizedWithoutTokenKeepsReason() async {
        
            // Arrange : préparer
            // Un ancien jeton traîne, l'API répond 401 avec son message
            var expired = false
            let tokens = InMemoryTokenStore(token: "ancien-jeton")
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { expired = true }
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data(#"{"error":true,"reason":"Identifiants invalides."}"#.utf8)
        
            // Act : agir
            var caught: APIError?
        
            do {
            
                _ = try await client.perform(path: "main/auth/login", method: .post, isAuthenticated: false)
            
            } catch let error as APIError {
            
                caught = error
            
            } catch { }
        
            StubURLProtocol.body = Data("{}".utf8)
        
            // Assert : vérifier
            // Message de l'API gardé, aucun jeton envoyé, pas d'expiration de session
            #expect(caught?.message == "Identifiants invalides.")
            #expect(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization") == nil)
            #expect(!expired)
            #expect(tokens.token == "ancien-jeton")
        
        }
    
    }
}

extension NetworkTests.IosLogInTests {
    
    // MARK: - Aides
    
    private func makeSession(_ auth: StubAuthService) -> SessionStore {
        
        SessionStore(keychain: auth.tokens, service: auth)
        
    }
    
}
