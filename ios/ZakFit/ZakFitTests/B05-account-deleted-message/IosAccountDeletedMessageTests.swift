// Tests du ticket account-deleted-message (B05) : un 401 en retard après la déconnexion ou la suppression du compte n'affiche pas « Session expirée » ; un Keychain illisible ramène à la connexion avec son message.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("B05 · account-deleted-message : pas de « Session expirée » après la suppression", .serialized)
    struct IosAccountDeletedMessageTests {
        
        @Test("Un 401 qui arrive après la fermeture de la session ne la déclare pas expirée")
        func testLate401AfterLogoutDoesNotExpire() async throws {
            
            // Arrange : préparer
            // Une session ouverte ; elle se ferme pendant que la requête est en route
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let store = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await store.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            var expirations = 0
            client.onUnauthorized = { expirations += 1; store.expireSession() }
            StubURLProtocol.result = .success(401)
            StubURLProtocol.whileLoading = { tokens.token = nil }
            defer { StubURLProtocol.whileLoading = nil }
            
            // Act : agir
            await #expect(throws: APIError.self) {
                
                _ = try await client.perform(path: "main/me")
                
            }
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // La requête portait bien le jeton, mais la réponse est périmée : pas d'expiration
            #expect(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-de-kayla")
            #expect(expirations == 0)
            #expect(store.errorMessage == nil)
            
        }
        
        @Test("Un 401 sur une requête partie sans jeton ne déclare pas la session expirée")
        func testUnauthorizedWithoutTokenDoesNotExpire() async throws {
            
            // Arrange : préparer
            // Plus de jeton dans le trousseau (session déjà fermée)
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: InMemoryTokenStore(), session: StubURLProtocol.makeSession())
            var expirations = 0
            client.onUnauthorized = { expirations += 1 }
            StubURLProtocol.result = .success(401)
            StubURLProtocol.lastRequest = nil
            
            // Act : agir
            await #expect(throws: APIError.self) {
                
                _ = try await client.perform(path: "main/me")
                
            }
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // La requête est bien partie, sans en-tête, et aucune expiration
            #expect(StubURLProtocol.lastRequest?.url?.path == "/main/me")
            #expect(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization") == nil)
            #expect(expirations == 0)
            
        }
        
        @Test("Un 401 avec un jeton qui a changé entre-temps garde la nouvelle session")
        func testUnauthorizedWithReplacedTokenKeepsNewSession() async throws {
            
            // Arrange : préparer
            // Une nouvelle connexion remplace le jeton pendant que l'ancienne requête est en route
            let tokens = InMemoryTokenStore(token: "ancien-jeton")
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            var expirations = 0
            client.onUnauthorized = { expirations += 1 }
            StubURLProtocol.result = .success(401)
            StubURLProtocol.whileLoading = { tokens.token = "nouveau-jeton" }
            defer { StubURLProtocol.whileLoading = nil }
            
            // Act : agir
            await #expect(throws: APIError.self) {
                
                _ = try await client.perform(path: "main/me")
                
            }
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // Le nouveau jeton n'est pas effacé, la session n'expire pas
            #expect(tokens.token == "nouveau-jeton")
            #expect(expirations == 0)
            
        }
        
        @Test("Après la suppression du compte, une requête encore lancée laisse l'écran de connexion sans message")
        func testDeleteAccountThenLate401ShowsNoMessage() async throws {
            
            // Arrange : préparer
            // Une session ouverte, branchée comme dans l'app
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let store = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await store.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { store.expireSession() }
            StubURLProtocol.result = .success(401)
            
            // Act : agir
            // Le compte est supprimé, puis un écran qui se ferme lance encore une requête (refusée)
            try await store.deleteAccount()
            _ = try? await client.perform(path: "main/goals")
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // Retour à la connexion, sans bandeau « Session expirée »
            #expect(!store.isLoggedIn)
            #expect(store.errorMessage == nil)
            
        }
        
        @Test("Un 401 alors que le Keychain est devenu illisible ramène à la connexion avec un message")
        func testUnreadableKeychainOn401ClosesSession() async throws {
            
            // Arrange : préparer
            // Une session ouverte, branchée comme dans l'app ; le Keychain tombe en erreur pendant l'appel
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let store = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await store.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            var expirations = 0
            client.onUnauthorized = { expirations += 1 }
            client.onSessionUnreadable = { store.closeUnreadableSession() }
            StubURLProtocol.result = .success(401)
            StubURLProtocol.whileLoading = { tokens.readError = KeychainError.status(-25308) }
            defer { StubURLProtocol.whileLoading = nil }
            
            // Act : agir
            _ = try? await client.perform(path: "main/me")
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // Jeton effacé, pas de « Session expirée », retour à la connexion avec le message « session non vérifiée »
            #expect(tokens.token == nil)
            #expect(expirations == 0)
            #expect(!store.isLoggedIn)
            #expect(store.errorMessage == "Ta session n'a pas pu être vérifiée. Vérifie ta connexion et reconnecte-toi.")
            
        }
        
        @Test("Un Keychain illisible dès l'envoi ramène aussi à la connexion, sans jeton envoyé")
        func testUnreadableKeychainBeforeSendClosesSession() async throws {
            
            // Arrange : préparer
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let store = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await store.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            tokens.readError = KeychainError.status(-25308)
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            var expirations = 0
            client.onUnauthorized = { expirations += 1 }
            client.onSessionUnreadable = { store.closeUnreadableSession() }
            StubURLProtocol.result = .success(401)
            StubURLProtocol.lastRequest = nil
            
            // Act : agir
            _ = try? await client.perform(path: "main/me")
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // Requête partie sans jeton, jeton effacé, pas de « Session expirée », mais retour à la connexion avec le message
            #expect(StubURLProtocol.lastRequest?.url?.path == "/main/me")
            #expect(tokens.token == nil)
            #expect(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization") == nil)
            #expect(expirations == 0)
            #expect(!store.isLoggedIn)
            #expect(store.errorMessage == "Ta session n'a pas pu être vérifiée. Vérifie ta connexion et reconnecte-toi.")
            
        }
        
        @Test("L'écran de connexion titre le bandeau selon la raison : « Session fermée » ou « Session expirée »")
        func testLogInBannerTitleFollowsReason() async throws {
            
            // Arrange : préparer
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let store = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            let viewModel = LogInViewModel(sessionStore: store)
            
            // Act : agir
            store.closeUnreadableSession()
            
            // Assert : vérifier
            #expect(viewModel.sessionTitle == "Session fermée")
            
            // Act : agir
            store.expireSession()
            
            // Assert : vérifier
            #expect(viewModel.sessionTitle == "Session expirée")
            #expect(viewModel.sessionMessage == "Ta session a expiré. Reconnecte-toi.")
            
        }
        
    }
}
