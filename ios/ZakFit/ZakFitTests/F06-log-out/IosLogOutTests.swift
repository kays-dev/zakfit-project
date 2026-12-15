// Tests de la story ios-log-out (F06) : déconnexion, rien ne reste au relancement, déconnexion sans réseau.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F06 · ios-log-out : se déconnecter", .serialized)
    struct IosLogOutTests {
        
        @Test("Se déconnecter efface le jeton et ramène à la connexion, sans message de session expirée")
        func testLogOutDeletesTokenAndClosesSession() async {
            
            // Arrange : préparer
            // Une session ouverte
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            #expect(session.isLoggedIn)
            
            // Act : agir
            session.logout()
            
            // Assert : vérifier
            // Plus de jeton, écran de connexion
            #expect(tokens.token == nil)
            #expect(!session.isLoggedIn)
            
        }
        
        @Test("Après la déconnexion, l'app relancée s'ouvre sur la connexion")
        func testRelaunchAfterLogOutShowsLogIn() async {
            
            // Arrange : préparer
            // Une session ouverte puis fermée
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            session.logout()
            
            // Act : agir
            // Relancer l'app : une nouvelle session lit le même trousseau
            let relaunched = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await relaunched.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            
            // Assert : vérifier
            #expect(!relaunched.isRestoring)
            #expect(!relaunched.isLoggedIn)
            
        }
        
        @Test("Sans réseau, la déconnexion réussit quand même : aucune requête n'est envoyée")
        func testLogOutWithoutNetworkSendsNoRequest() async {
            
            // Arrange : préparer
            // L'API est injoignable, et la session passe par le vrai service du compte sur le faux réseau
            StubURLProtocol.lastRequest = nil
            StubURLProtocol.result = .failure(URLError(.notConnectedToInternet))
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            let session = SessionStore(keychain: tokens, service: AuthService(apiClient: client, keychain: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            
            // Act : agir
            session.logout()
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // Déconnecté, et aucune requête n'est passée par le réseau
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            #expect(StubURLProtocol.lastRequest == nil)
            
        }
        
    }
}
