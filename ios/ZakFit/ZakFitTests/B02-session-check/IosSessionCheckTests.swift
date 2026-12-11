// Tests du bug B02 : au lancement, le token est vérifié auprès de l'API (jeton valide, sans jeton, jeton refusé, API injoignable).

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("B02 · vérifier la session au lancement", .serialized)
    struct IosSessionCheckTests {
        
        @Test("Un token accepté par l'API ouvre la barre d'onglets, après une seule lecture du profil")
        func testValidTokenOpensTabs() async {
            
            // Arrange : préparer
            let session = SessionStore(keychain: InMemoryTokenStore(token: "jeton-valide"), service: StubAuthService())
            let service = StubProfileService()
            
            // Act : agir
            await session.restoreSession(checkingWith: service)
            
            // Assert : vérifier
            #expect(service.fetchCalls == 1)
            #expect(!session.isRestoring)
            #expect(session.isLoggedIn)
            
        }
        
        @Test("Sans token : écran de connexion, aucun appel à l'API")
        func testNoTokenSkipsCall() async {
            
            // Arrange : préparer
            let session = SessionStore(keychain: InMemoryTokenStore(), service: StubAuthService())
            let service = StubProfileService()
            
            // Act : agir
            await session.restoreSession(checkingWith: service)
            
            // Assert : vérifier
            #expect(service.fetchCalls == 0)
            #expect(!session.isRestoring)
            #expect(!session.isLoggedIn)
            #expect(session.errorMessage == nil)
            
        }
        
        @Test("Un token refusé (401) est effacé et ramène à la connexion avec « session expirée », sans ouvrir les onglets")
        func testRejectedTokenReturnsToLogIn() async {
            
            // Arrange : préparer
            // Le vrai service du profil sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            // Act : agir
            await session.restoreSession(checkingWith: ProfileService(apiClient: client))
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // Profil demandé avec le token, puis retour à la connexion
            #expect(StubURLProtocol.lastRequest?.url?.path == "/main/me")
            #expect(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(!session.isRestoring)
            #expect(!session.isLoggedIn)
            #expect(session.errorMessage == "Ta session a expiré. Reconnecte-toi.")
            #expect(tokens.token == nil)
            
        }
        
        @Test("API injoignable au lancement : la session est gardée (pas de déconnexion à tort)")
        func testUnreachableApiKeepsSession() async {
            
            // Arrange : préparer
            let tokens = InMemoryTokenStore(token: "jeton-valide")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            let service = StubProfileService()
            service.fetchError = APIError.unreachable
            
            // Act : agir
            await session.restoreSession(checkingWith: service)
            
            // Assert : vérifier
            #expect(session.isLoggedIn)
            #expect(tokens.token == "jeton-valide")
            #expect(session.errorMessage == nil)
            
        }
        
    }
}
