// Tests de la story ios-add-activity (F17) : liste et recherche des sports, étapes, durée invalide, ajout sans calories, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F17 · ios-add-activity : ajouter une activité", .serialized)
    struct IosAddActivityTests {
        
        @Test("Les sports s'affichent en français, par ordre alphabétique, et la recherche les filtre")
        func testTypesAreTranslatedAndSearchable() async {
            
            // Arrange : préparer
            let viewModel = AddActivityViewModel(service: StubActivityService())
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.filteredTypes.map(\.title) == ["Course à pied", "Marche", "Musculation", "Natation", "Vélo", "Yoga"])
            
            // Act : agir
            viewModel.searchText = "vél"
            
            // Assert : vérifier
            #expect(viewModel.filteredTypes.map(\.title) == ["Vélo"])
            
            // Act : agir
            viewModel.searchText = "curling"
            
            // Assert : vérifier
            #expect(viewModel.isSearchEmpty)
            
        }
        
        @Test("« Continuer » reste désactivé tant qu'aucun sport n'est choisi, puis mène à la séance (maintenant par défaut)")
        func testStepsFollowTheSelection() async {
            
            // Arrange : préparer
            let viewModel = AddActivityViewModel(service: StubActivityService())
            await viewModel.load()
            
            // Assert : vérifier
            #expect(!viewModel.canContinue)
            
            // Act : agir
            viewModel.select(viewModel.filteredTypes[0])
            await viewModel.next()
            
            // Assert : vérifier
            #expect(viewModel.step == 2)
            #expect(viewModel.primaryButtonTitle == "Enregistrer la séance")
            #expect(abs(viewModel.performedAt.timeIntervalSinceNow) < 60)
            
        }
        
        @Test("Une durée vide ou hors 1–1440 min affiche un message sous le champ et désactive le bouton ; rien n'est envoyé")
        func testInvalidDurationIsNotSent() async {
            
            // Arrange : préparer
            let service = StubActivityService()
            let viewModel = AddActivityViewModel(service: service)
            await viewModel.load()
            viewModel.select(viewModel.filteredTypes[0])
            await viewModel.next()
            
            for duration in ["", "0", "1441"] {
                
                // Act : agir
                viewModel.durationText = duration
                viewModel.leave(.duration)
                await viewModel.next()
                
                // Assert : vérifier
                #expect(viewModel.error(for: .duration) == "Indique une durée entre 1 et 1440 minutes.")
                #expect(!viewModel.canContinue)
                
            }
            
            #expect(service.addCalls.isEmpty)
            
        }
        
        @Test("Avec les calories laissées vides, la séance est enregistrée sans calories et l'écran se ferme")
        func testEmptyCaloriesAreSentAsNil() async {
            
            // Arrange : préparer
            let service = StubActivityService()
            let viewModel = AddActivityViewModel(service: service)
            await viewModel.load()
            let running = viewModel.filteredTypes[0]
            viewModel.select(running)
            await viewModel.next()
            
            // Act : agir
            viewModel.durationText = "45"
            viewModel.caloriesText = ""
            await viewModel.next()
            
            // Assert : vérifier
            let request = service.addCalls.first
            #expect(service.addCalls.count == 1)
            #expect(request?.activityTypeId == running.id && request?.durationMin == 45 && request?.burnedCalories == nil)
            #expect(viewModel.addedActivity?.durationMin == 45)
            
        }
        
        @Test("Une session expirée à l'ajout ramène à la connexion (jeton effacé)")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service des activités sur le faux réseau
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = AddActivityViewModel(service: ActivityService(apiClient: client))
            StubURLProtocol.result = .success(200)
            StubURLProtocol.body = Data(#"[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"running"}]"#.utf8)
            await viewModel.load()
            viewModel.select(viewModel.filteredTypes[0])
            await viewModel.next()
            viewModel.durationText = "30"
            
            // Act : agir
            // L'API refuse le jeton à l'enregistrement
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            await viewModel.next()
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // POST /main/activities avec le jeton, puis retour à la connexion
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.httpMethod == "POST" && request.url?.path == "/main/activities")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
    }
}
