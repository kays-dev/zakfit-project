// Tests de la story ios-api-client (F03) : token dans le Keychain, session expirée, API injoignable.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F03 · ios-api-client : parler à l'API en toute sécurité", .serialized)
    struct IosApiClientTests {
    
        @Test("Le token est enregistré, relu puis effacé dans le Keychain")
        func testTokenIsStoredInKeychain() throws {
        
            // Arrange : préparer
            // Un trousseau réservé aux tests, vide au départ
            let keychain = KeychainService(service: "ZakFitTests")
            try keychain.deleteToken()
        
            // Act : agir
            // Enregistrer un token
            try keychain.save(token: "jeton-du-test")
        
            // Assert : vérifier
            // Il se relit à l'identique
            #expect(try keychain.readToken() == "jeton-du-test")
        
            // Act : agir
            // L'effacer
            try keychain.deleteToken()
        
            // Assert : vérifier
            // Il n'existe plus
            #expect(throws: KeychainError.self) { try keychain.readToken() }
        
        }
    
        @Test("Un refus de l'API (401) efface le token et ramène à la connexion")
        func testUnauthorizedClearsTokenAndExpiresSession() async throws {
        
            // Arrange : préparer
            // Une session ouverte, et une API qui refuse le token
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let store = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await store.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { store.expireSession() }
            StubURLProtocol.result = .success(401)
        
            // Act : agir
            // Appeler une route protégée
            await #expect(throws: APIError.self) {
            
                _ = try await client.perform(path: "main/meals")
            
            }
        
            // Assert : vérifier
            // Le token est parti avec l'en-tête attendu, puis effacé ; retour à la connexion avec un message
            #expect(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(tokens.token == nil)
            #expect(!store.isLoggedIn)
            #expect(store.errorMessage == "Ta session a expiré. Reconnecte-toi.")
        
        }
    
        @Test("Une API injoignable donne un message générique, sans plantage")
        func testUnreachableApiGivesGenericMessage() async throws {
        
            // Arrange : préparer
            // Le réseau échoue (API arrêtée)
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: InMemoryTokenStore(), session: StubURLProtocol.makeSession())
            StubURLProtocol.result = .failure(URLError(.cannotConnectToHost))
        
            // Act : agir
            var caught: APIError?
        
            do {
            
                _ = try await client.perform(path: "main/meals")
            
            } catch let error as APIError {
            
                caught = error
            
            } catch {
            
                Issue.record("Erreur inattendue : \(error)")
            
            }
        
            // Assert : vérifier
            // Erreur lisible, avec un message générique pour l'utilisateur
            let error = try #require(caught)
            #expect(error.message == "Une erreur est survenue. Vérifie ta connexion et réessaie.")
        
        }
    
    }
}
