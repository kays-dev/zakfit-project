// Tests de la story ios-goals (F10) : consultation, enregistrement, hors bornes, mode automatique, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F10 · ios-goals : écran Objectifs", .serialized)
    struct IosGoalsTests {
        
        @Test("Le chargement affiche l'objectif en cours (calories et leur mode, macros, activité, poids visé) ; sans objectif, l'écran vide permet d'en créer un")
        func testLoadShowsCurrentGoal() async {
            
            // Arrange : préparer
            let viewModel = GoalsViewModel(service: StubGoalService())
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded)
            #expect(viewModel.calorieMode == .auto && !viewModel.isCaloriesEditable)
            #expect(viewModel.caloriesText == "1920")
            #expect(viewModel.proteinText == "130" && viewModel.carbsText == "200" && viewModel.fatText == "60")
            #expect(viewModel.sessionsText == "4" && viewModel.minutesText == "180" && viewModel.burnedText == "1500")
            #expect(viewModel.targetWeightText == "65")
            #expect(!viewModel.isEmpty)
            
            // Arrange : préparer
            // Aucun objectif encore (404)
            let emptyService = StubGoalService()
            emptyService.fetchError = APIError.badStatus(404)
            let emptyViewModel = GoalsViewModel(service: emptyService)
            
            // Act : agir
            await emptyViewModel.load()
            emptyViewModel.caloriesText = ""
            await emptyViewModel.save()
            
            // Assert : vérifier
            // État vide affiché, et un objectif automatique peut être enregistré
            #expect(emptyViewModel.loadState == .loaded)
            #expect(emptyService.saveCalls.count == 1)
            #expect(!emptyViewModel.isEmpty)
            
        }
        
        @Test("Un objectif manuel valide est envoyé pour aujourd'hui, confirmé, et l'écran montre l'objectif enregistré")
        func testSaveManualGoalConfirms() async {
            
            // Arrange : préparer
            let service = StubGoalService()
            let viewModel = GoalsViewModel(service: service)
            await viewModel.load()
            
            // Act : agir
            // Passer en manuel, 2100 kcal, sans objectif de lipides
            viewModel.calorieMode = .manual
            viewModel.caloriesText = "2100"
            viewModel.fatText = ""
            await viewModel.save()
            
            // Assert : vérifier
            let request = service.saveCalls.first
            #expect(service.saveCalls.count == 1)
            #expect(request?.calorieMode == .manual && request?.dailyCalories == 2100 && request?.fatG == nil)
            #expect(request.map { Calendar.current.isDateInToday($0.startDate) } == true)
            #expect(viewModel.confirmationMessage == "Objectifs enregistrés.")
            #expect(viewModel.goal?.dailyCalories == 2100)
            
        }
        
        @Test("Une valeur hors bornes affiche un message sous le champ et rien n'est envoyé")
        func testOutOfRangeValueIsNotSent() async {
            
            // Arrange : préparer
            let service = StubGoalService()
            let viewModel = GoalsViewModel(service: service)
            await viewModel.load()
            
            // Act : agir
            // 22 séances, puis quitter le champ ; puis tenter d'enregistrer
            viewModel.sessionsText = "22"
            viewModel.leave(.sessions)
            await viewModel.save()
            
            // Assert : vérifier
            #expect(viewModel.error(for: .sessions) == "Entre 0 et 21 séances.")
            #expect(!viewModel.canSave)
            #expect(service.saveCalls.isEmpty)
            
        }
        
        @Test("En mode automatique, les calories ne sont ni contrôlées ni envoyées : l'API les calcule")
        func testAutoModeLetsApiComputeCalories() async {
            
            // Arrange : préparer
            // Un objectif manuel, l'API calculera 1880 kcal
            var manual = PreviewGoalService.kayla
            manual.calorieMode = .manual
            let service = StubGoalService(calories: 1880, goal: manual)
            let viewModel = GoalsViewModel(service: service)
            await viewModel.load()
            
            // Act : agir
            // Repasser en automatique avec des calories fausses dans le champ
            viewModel.calorieMode = .auto
            viewModel.caloriesText = "12"
            await viewModel.save()
            
            // Assert : vérifier
            #expect(service.saveCalls.first?.calorieMode == .auto)
            #expect(service.saveCalls.first?.dailyCalories == nil)
            #expect(viewModel.caloriesText == "1880")
            
        }
        
        @Test("Une session expirée à l'enregistrement ramène à la connexion (jeton effacé)")
        func testExpiredSessionOnSaveReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service des objectifs sur le faux réseau (lecture avec le jour de l'iPhone) ; objectif manuel : pas de calcul à l'ouverture (F11)
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = GoalsViewModel(service: GoalService(apiClient: client))
            StubURLProtocol.result = .success(200)
            StubURLProtocol.body = Data(#"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","startDate":"2026-12-11T00:00:00Z","calorieMode":"manual","dailyCalories":1920,"proteinG":130}"#.utf8)
            await viewModel.load()
            #expect(viewModel.loadState == .loaded)
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd"
            #expect(StubURLProtocol.lastRequest?.url?.query == "date=\(formatter.string(from: Date()))")
            
            // Act : agir
            // L'API refuse le jeton à l'enregistrement
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            await viewModel.save()
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // POST /main/goals avec le jeton, puis retour à la connexion
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.httpMethod == "POST" && request.url?.path == "/main/goals")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
    }
}
