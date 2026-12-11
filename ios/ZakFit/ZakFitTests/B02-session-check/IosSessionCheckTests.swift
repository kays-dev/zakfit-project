// Tests du bug B02 : au lancement, le token est vérifié auprès de l'API (jeton valide, refusé, API injoignable, sans jeton).

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("B02 · vérifier la session au lancement", .serialized)
    struct IosSessionCheckTests {
        
        @Test("Un token accepté par l'API ouvre la barre d'onglets ; sans token, rien n'est demandé à l'API")
        func testValidTokenOpensTabsAndNoTokenSkipsCall() async {
            
            // Arrange : préparer
            // Une session avec un token, une sans
            let withToken = SessionStore(keychain: InMemoryTokenStore(token: "jeton-valide"), service: StubAuthService())
            let withoutToken = SessionStore(keychain: InMemoryTokenStore(), service: StubAuthService())
            let service = StubProfileService()
            service.fetchError = nil
            
            // Act : agir
            await withToken.restoreSession(checkingWith: service)
            
            // Assert : vérifier
            #expect(!withToken.isRestoring)
            #expect(withToken.isLoggedIn)
            
            // Act : agir
            // Sans token : un service qui échouerait prouve qu'il n'est pas appelé
            service.fetchError = APIError.badStatus(401)
            await withoutToken.restoreSession(checkingWith: service)
            
            // Assert : vérifier
            #expect(!withoutToken.isLoggedIn)
            #expect(withoutToken.errorMessage == nil)
            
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
            #expect(StubURLProtocol.lastRequest?.url?.path == "/main/me")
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
