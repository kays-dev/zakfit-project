// Tests de la story ios-day-meals (F16) : résumé du jour, filtres et ajout depuis une carte, journée vide, autre jour et minuit, erreur et chargements croisés, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F16 · ios-day-meals : écran Repas", .serialized)
    struct IosDayMealsTests {
        
        // Samedi 12 décembre 2026, 8 h à Paris
        private let calendar: Calendar = {
            
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            return calendar
            
        }()
        
        private var now: Date {
            
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 8))!
            
        }
        
        // Horloge qu'on fait avancer (passage de minuit)
        private final class Clock {
            
            var date: Date
            
            init(_ date: Date) { self.date = date }
            
        }
        
        @Test("La journée affiche consommé, restant « sur 1920 », brûlé, l'anneau (part de l'objectif consommée) et les macros (sans cible : valeur seule, barre vide) ; sans objectif ce jour-là : « — »")
        func testDaySummary() async throws {
            
            // Arrange : préparer
            let service = StubMealService()
            service.day = DayMealsResponse(date: now, meals: PreviewMealService.meals, total: Nutrients(kcal: 1060.4, protein: 56, carbs: 139.2, fat: 18), burnedKcal: 410, goal: .init(dailyCalories: 1920, proteinG: 130, carbsG: nil, fatG: 60), remainingKcal: 1269.6)
            let viewModel = MealsViewModel(service: service, calendar: calendar, now: { now })
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded)
            #expect(service.dayCalls.first?.day == calendar.startOfDay(for: now))
            #expect(viewModel.meals.map(\.mealType) == [.breakfast, .lunch])
            #expect(viewModel.consumedText == "1060" && viewModel.burnedText == "410" && viewModel.remainingText == "1270")
            #expect(viewModel.ringCaption == "kcal restantes\nsur 1920")
            // Arc : part de l'objectif consommée, 1060,4 / 1920
            #expect(abs(viewModel.ringProgress - 1060.4 / 1920) < 0.001)
            #expect(viewModel.macros.map(\.text) == ["56 / 130 g", "139 g", "18 / 60 g"])
            #expect(viewModel.macros[1].progress == 0 && viewModel.macros[2].progress == 0.3)
            #expect(viewModel.dayTitle == nil && viewModel.canAdd)
            
            // Act : agir
            // Un jour antérieur au premier objectif
            service.day = DayMealsResponse(date: now, meals: [], total: .zero, burnedKcal: 0, goal: nil, remainingKcal: nil)
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.remainingText == "—" && viewModel.ringCaption == "pas d'objectif\nce jour-là" && viewModel.ringProgress == 0)
            
        }
        
        @Test("Une puce recharge la journée filtrée par l'API (type de repas, plus de 500 kcal) ; sans résultat, la carte vide le dit ; « + Ajouter » d'une carte ouvre la recherche sur ce repas et un ajout recharge l'écran")
        func testFiltersAreAppliedByAPI() async throws {
            
            // Arrange : préparer
            let service = StubMealService()
            let viewModel = MealsViewModel(service: service, calendar: calendar, now: { now })
            await viewModel.load()
            
            // Act : agir
            await viewModel.select(.mealType(.dinner))
            
            // Assert : vérifier
            #expect(service.dayCalls.last?.mealType == .dinner && service.dayCalls.last?.minKcal == nil)
            
            // Act : agir
            // Rien au-dessus de 500 kcal, mais une journée qui n'est pas vide
            service.day = DayMealsResponse(date: now, meals: [], total: Nutrients(kcal: 420, protein: 0, carbs: 0, fat: 0), burnedKcal: 0, goal: nil, remainingKcal: nil)
            await viewModel.select(.over500)
            
            // Assert : vérifier
            #expect(service.dayCalls.last?.mealType == nil && service.dayCalls.last?.minKcal == 500)
            #expect(viewModel.filter == .over500)
            #expect(viewModel.emptyTitle == "Aucun repas pour ce filtre")
            
            // Act : agir
            // La même puce ne recharge pas
            await viewModel.select(.over500)
            
            // Assert : vérifier
            #expect(service.dayCalls.count == 3)
            #expect(MealsViewModel.Filter.allCases.map(\.title) == ["Tous", "Petit-déj.", "Déjeuner", "Dîner", "Collation", "> 500 kcal"])
            
            // Arrange : préparer
            let tabs = MainTabViewModel()
            
            // Act : agir
            // « + Ajouter un aliment » de la carte du dîner, puis un ajout confirmé
            tabs.addFood(to: .dinner)
            tabs.didAdd("1 aliment ajouté")
            
            // Assert : vérifier
            // La recherche s'ouvre sur le dîner ; l'écran Repas a une nouvelle version à charger
            #expect(tabs.presentedAction == .searchFood && tabs.addMealType == .dinner)
            #expect(tabs.dataVersion == 1 && tabs.toastMessage == "1 aliment ajouté")
            
            // Act : agir
            // Le menu « + » repart du repas de l'heure
            tabs.open(.searchFood)
            
            // Assert : vérifier
            #expect(tabs.addMealType == nil)
            
        }
        
        @Test("Journée vide : une carte « Aucun repas aujourd'hui » ; un autre jour s'affiche sous le titre, sans ajout ; jamais de jour futur ; « Aujourd'hui » revient ; après minuit, l'écran passe au nouveau jour")
        func testEmptyDayAndOtherDay() async throws {
            
            // Arrange : préparer
            let service = StubMealService()
            let clock = Clock(now)
            let viewModel = MealsViewModel(service: service, calendar: calendar, now: { clock.date })
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.meals.isEmpty)
            #expect(viewModel.emptyTitle == "Aucun repas aujourd'hui" && viewModel.emptyMessage == "Commence par ton petit-déjeuner.")
            
            // Act : agir
            await viewModel.select(day: now.addingTimeInterval(-86_400))
            
            // Assert : vérifier
            #expect(viewModel.dayTitle == "Vendredi 11 décembre")
            #expect(viewModel.emptyTitle == "Aucun repas ce jour-là" && !viewModel.canAdd)
            #expect(service.dayCalls.last?.day == calendar.date(from: DateComponents(year: 2026, month: 12, day: 11)))
            
            // Act : agir
            await viewModel.select(day: now.addingTimeInterval(3 * 86_400))
            
            // Assert : vérifier
            // Un jour futur ramène à aujourd'hui
            #expect(viewModel.isToday && viewModel.dayTitle == nil && viewModel.canAdd)
            
            // Act : agir
            await viewModel.select(day: now.addingTimeInterval(-86_400))
            await viewModel.goToToday()
            
            // Assert : vérifier
            #expect(viewModel.isToday && service.dayCalls.count == 5)
            
            // Act : agir
            // Minuit passe, l'app reste ouverte : le rechargement suit le nouveau jour
            clock.date = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 0, minute: 30)))
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.isToday && viewModel.canAdd)
            #expect(service.dayCalls.last?.day == calendar.date(from: DateComponents(year: 2026, month: 12, day: 13)))
            
        }
        
        @Test("Une erreur réseau affiche un message et « Réessayer » recharge la journée ; deux puces touchées vite : la dernière gagne, même si sa réponse arrive avant")
        func testErrorRetryAndQuickSelections() async throws {
            
            // Arrange : préparer
            let service = StubMealService()
            service.dayError = APIError.unreachable
            let viewModel = MealsViewModel(service: service, calendar: calendar, now: { now })
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .failed(APIError.unreachable.message))
            
            // Act : agir
            service.dayError = nil
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded && service.dayCalls.count == 2)
            
            // Arrange : préparer
            // Le dîner répond lentement, « > 500 kcal » tout de suite
            service.delays = [.zero, .zero, .milliseconds(300), .zero]
            service.dayFor = { mealType, _ in
                
                DayMealsResponse(date: now, meals: mealType == .dinner ? [PreviewMealService.meals[1]] : [], total: .zero, burnedKcal: 0, goal: nil, remainingKcal: nil)
                
            }
            
            // Act : agir
            async let dinner: Void = viewModel.select(.mealType(.dinner))
            try await Task.sleep(for: .milliseconds(50))
            await viewModel.select(.over500)
            await dinner
            
            // Assert : vérifier
            // La réponse du dîner, arrivée en dernier, est ignorée
            #expect(viewModel.filter == .over500 && viewModel.meals.isEmpty)
            
        }
        
        @Test("Une session expirée au chargement ramène à la connexion (jeton effacé) ; la demande porte le jour et le fuseau de l'iPhone")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service des repas sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: StubProfileService())
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = MealsViewModel(service: MealService(apiClient: client))
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            // Act : agir
            await viewModel.load()
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // GET /main/meals?date=…&tz=… avec le jeton, sans filtre, puis retour à la connexion
            let request = try #require(StubURLProtocol.lastRequest)
            let items = URLComponents(url: try #require(request.url), resolvingAgainstBaseURL: false)?.queryItems ?? []
            #expect(request.httpMethod == "GET" && request.url?.path == "/main/meals")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(items.first { $0.name == "date" }?.value?.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil)
            #expect(items.first { $0.name == "tz" }?.value == TimeZone.current.identifier)
            #expect(!items.contains { $0.name == "mealType" || $0.name == "minKcal" })
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
    }
}
