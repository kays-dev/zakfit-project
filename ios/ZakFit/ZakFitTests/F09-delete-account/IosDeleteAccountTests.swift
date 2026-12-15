// Tests de la story ios-delete-account (F09) : suppression réussie, échec gardant la session, requête envoyée, session expirée, relancement.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F09 · ios-delete-account : supprimer son compte", .serialized)
    struct IosDeleteAccountTests {
        
        @Test("Une suppression réussie ferme la session et efface le jeton : retour à la connexion")
        func testDeleteClosesSession() async throws {
            
            // Arrange : préparer
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let auth = StubAuthService(tokens: tokens)
            let session = SessionStore(keychain: tokens, service: auth)
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            
            // Act : agir
            try await session.deleteAccount()
            
            // Assert : vérifier
            #expect(auth.deleteCalls == 1)
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
        @Test("Si l'API ne répond pas, le Profil affiche le message et la session reste ouverte")
        func testFailedDeleteShowsMessageAndKeepsSession() async {
            
            // Arrange : préparer
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let auth = StubAuthService(tokens: tokens)
            auth.deleteError = APIError.unreachable
            let session = SessionStore(keychain: tokens, service: auth)
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let viewModel = ProfileViewModel(store: ProfileStore(service: StubProfileService()))
            
            // Act : agir
            await viewModel.deleteAccount(using: session)
            
            // Assert : vérifier
            #expect(viewModel.deleteErrorMessage == "Une erreur est survenue. Vérifie ta connexion et réessaie.")
            #expect(!viewModel.isDeleting)
            #expect(session.isLoggedIn)
            #expect(tokens.token == "jeton-de-kayla")
            
        }
        
        @Test("Le vrai service envoie DELETE /main/me avec le jeton")
        func testServiceSendsDeleteRequest() async throws {
            
            // Arrange : préparer
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            let service = AuthService(apiClient: client, keychain: tokens)
            StubURLProtocol.result = .success(204)
            StubURLProtocol.body = Data()
            
            defer {
                
                StubURLProtocol.result = .success(200)
                StubURLProtocol.body = Data("{}".utf8)
                
            }
            
            // Act : agir
            try await service.deleteAccount()
            
            // Assert : vérifier
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.httpMethod == "DELETE" && request.url?.path == "/main/me")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-de-kayla")
            
        }
        
        @Test("Une session expirée à la suppression ramène à la connexion (jeton effacé)")
        func testExpiredSessionReturnsToLogIn() async {
            
            // Arrange : préparer
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            let session = SessionStore(keychain: tokens, service: AuthService(apiClient: client, keychain: tokens))
            client.onUnauthorized = { session.expireSession() }
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            // Act : agir
            try? await session.deleteAccount()
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            #expect(!session.isLoggedIn)
            #expect(session.errorMessage == "Ta session a expiré. Reconnecte-toi.")
            #expect(tokens.token == nil)
            
        }
        
        @Test("Après la suppression, l'app relancée s'ouvre sur la connexion, sans appel à l'API")
        func testRelaunchAfterDeleteShowsLogIn() async throws {
            
            // Arrange : préparer
            let tokens = InMemoryTokenStore(token: "jeton-de-kayla")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            try await session.deleteAccount()
            
            // Act : agir
            let profile = StubProfileService()
            let relaunched = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await relaunched.restoreSession(checkingWith: ProfileStore(service: profile))
            
            // Assert : vérifier
            #expect(!relaunched.isLoggedIn)
            #expect(profile.fetchCalls == 0)
            
        }
        
    }
}
