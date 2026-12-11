// Tests de la story ios-food-search (F12) : 2 lettres au moins, résultats, aucun résultat, choix, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F12 · ios-food-search : rechercher dans Ajouter un aliment", .serialized)
    struct IosFoodSearchTests {
        
        @Test("Avec moins de 2 lettres, rien n'est demandé à l'API ; « Mes aliments » se liste sans texte ; une frappe rapide ne lance que la dernière recherche")
        func testNeedsTwoLetters() async {
            
            // Arrange : préparer
            let service = StubFoodService()
            let viewModel = AddFoodViewModel(service: service)
            
            // Act : agir
            viewModel.searchText = "o"
            await viewModel.search()
            
            // Assert : vérifier
            #expect(viewModel.needsMoreLetters)
            #expect(service.searches.isEmpty)
            
            // Act : agir
            viewModel.searchText = ""
            viewModel.tab = .mine
            await viewModel.search()
            
            // Assert : vérifier
            #expect(service.searches.count == 1 && service.searches[0].mine)
            #expect(viewModel.results.map(\.name) == ["Mes œufs brouillés"])
            
            // Act : agir
            // Frappe rapide : la première recherche est annulée, seule la dernière part
            viewModel.tab = .search
            viewModel.searchText = "œu"
            viewModel.scheduleSearch()
            viewModel.searchText = "œuf"
            viewModel.scheduleSearch()
            try? await Task.sleep(for: .milliseconds(600))
            
            // Assert : vérifier
            #expect(service.searches.count == 2 && service.searches[1].text == "œuf")
            #expect(viewModel.loadState == .loaded)
            
        }
        
        @Test("Avec 2 lettres ou plus, la liste affiche les aliments avec leurs kcal pour 100 g et le badge « À moi » sur les miens")
        func testResultsShowKcalAndMineBadge() async {
            
            // Arrange : préparer
            let service = StubFoodService()
            let viewModel = AddFoodViewModel(service: service)
            
            // Act : agir
            viewModel.searchText = " œuf "
            await viewModel.search()
            
            // Assert : vérifier
            #expect(service.searches.first?.text == "œuf" && service.searches.first?.mine == false)
            #expect(viewModel.loadState == .loaded)
            #expect(viewModel.results.map(\.isMine) == [true, false, false])
            #expect(viewModel.results[1].kcalText == "134 kcal / 100 g")
            #expect(viewModel.results[1].emoji == "🥚")
            
        }
        
        @Test("Une recherche sans résultat affiche « Aucun aliment trouvé. »")
        func testNoResultShowsMessage() async {
            
            // Arrange : préparer
            let service = StubFoodService()
            service.foods = []
            let viewModel = AddFoodViewModel(service: service)
            
            // Act : agir
            viewModel.searchText = "curling"
            await viewModel.search()
            
            // Assert : vérifier
            #expect(viewModel.isEmpty)
            #expect(viewModel.emptyMessage == "Aucun aliment trouvé.")
            
        }
        
        @Test("Toucher un aliment le sélectionne pour la saisie de la quantité ; le toucher à nouveau le retire")
        func testTapSelectsFood() async {
            
            // Arrange : préparer
            let viewModel = AddFoodViewModel(service: StubFoodService())
            viewModel.searchText = "œuf"
            await viewModel.search()
            let egg = viewModel.results[1]
            
            // Act : agir
            viewModel.toggle(egg)
            
            // Assert : vérifier
            #expect(viewModel.isSelected(egg))
            #expect(viewModel.selectionText == "1 aliment sélectionné")
            
            // Act : agir
            viewModel.toggle(egg)
            
            // Assert : vérifier
            #expect(viewModel.selectedFoods.isEmpty)
            #expect(viewModel.selectionText == "Aucun aliment sélectionné")
            
        }
        
        @Test("Une session expirée pendant la recherche ramène à la connexion (jeton effacé)")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service des aliments sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: StubProfileService())
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = AddFoodViewModel(service: FoodService(apiClient: client))
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            defer {
                
                StubURLProtocol.result = .success(200)
                
            }
            
            // Act : agir
            viewModel.searchText = "pomme"
            await viewModel.search()
            
            // Assert : vérifier
            // GET /main/foods?q=pomme avec le jeton, puis retour à la connexion
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.url?.path == "/main/foods")
            #expect(request.url?.query?.contains("q=pomme") == true)
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
    }
}
