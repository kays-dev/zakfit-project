// Tests de la story ios-activity-history (F18) : carte de la semaine et liste, filtres et tri, période choisie (et sa modale), erreur et chargements croisés, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F18 · ios-activity-history : écran Activités", .serialized)
    struct IosActivityHistoryTests {
        
        // Mercredi 16 décembre 2026, 10 h à Paris (semaine du lundi 14 au dimanche 20)
        private let calendar: Calendar = {
            
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            return calendar
            
        }()
        
        private var now: Date {
            
            date(16, hour: 10)
            
        }
        
        // Horloge qu'on fait avancer (passage de minuit)
        private final class Clock {
            
            var date: Date
            
            init(_ date: Date) { self.date = date }
            
        }
        
        private let running = ActivityTypeResponse(id: UUID(), name: "running")
        private let yoga = ActivityTypeResponse(id: UUID(), name: "yoga")
        
        @Test("La carte montre les minutes de chaque jour (aujourd'hui mis en avant), « 3 séances sur 4 » et « 135 min effectuées sur 180 » ; la liste, les plus récentes d'abord, avec « Cette semaine · 2 séances · 75 min » ; demande par défaut : la semaine, sans filtre")
        func testWeekCardAndList() async throws {
            
            // Arrange : préparer
            let service = StubActivityService()
            service.history = history(activities: [activity(running, day: 15, hour: 18, minutes: 45, calories: 410), activity(yoga, day: 14, hour: 7, minutes: 30, calories: nil)], days: [30, 60, 45, 0, 0, 0, 0], goal: WeekGoal(sessions: 4, activeMinutes: 180))
            let viewModel = ActivitiesViewModel(service: service, calendar: calendar, now: { now })
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded)
            #expect(service.historyCalls == [.init(day: calendar.startOfDay(for: now), period: .week, typeID: nil, minDuration: nil, sort: .dateDesc)])
            #expect(viewModel.bars.map(\.minutes) == [30, 60, 45, 0, 0, 0, 0])
            #expect(viewModel.bars.map(\.letter) == ["L", "M", "M", "J", "V", "S", "D"])
            #expect(viewModel.bars.filter(\.isHighlighted).map(\.id) == [2])
            #expect(viewModel.weekTitle == "Activité de la semaine")
            #expect(viewModel.sessionsText == "3" && viewModel.sessionsCaption == "séances sur 4")
            #expect(viewModel.minutesText == "135" && viewModel.minutesCaption == "min effectuées sur 180")
            #expect(viewModel.countText == "Cette semaine · 2 séances · 75 min" && viewModel.periodTitle == nil)
            #expect(viewModel.activities.map(\.durationMin) == [45, 30])
            #expect(ActivityCard.whenText(viewModel.activities[0].performedAt, calendar: calendar) == "Mardi 15 déc. · 18:00")
            #expect(running.icon == .footprints && ActivityTypeResponse(id: UUID(), name: "golf").icon == .activity)
            
            // Act : agir
            // Sans objectif hebdomadaire
            service.history = history(activities: [], days: [0, 0, 0, 0, 0, 0, 0], goal: nil)
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.sessionsCaption == "séances" && viewModel.minutesCaption == "min effectuées")
            
        }
        
        @Test("Une puce de type, « ≥ 30 min » et le tri rechargent la liste par l'API ; seules les puces des types déjà enregistrés existent ; sans séance : message et ajout")
        func testFiltersAndSort() async throws {
            
            // Arrange : préparer
            let service = StubActivityService()
            service.history = history(activities: [], days: [0, 0, 0, 0, 0, 0, 0], goal: nil, usedTypes: [running, yoga])
            let viewModel = ActivitiesViewModel(service: service, calendar: calendar, now: { now })
            await viewModel.load()
            
            // Act : agir
            await viewModel.select(type: running.id)
            await viewModel.toggleLongOnly()
            await viewModel.select(sort: .duration)
            
            // Assert : vérifier
            #expect(viewModel.usedTypes == [running, yoga])
            #expect(service.historyCalls.last == .init(day: calendar.startOfDay(for: now), period: .week, typeID: running.id, minDuration: 30, sort: .duration))
            #expect(service.historyCalls.count == 4)
            #expect(viewModel.emptyTitle == "Aucune séance pour cette période" && viewModel.emptyMessage == "Choisis « Tous types » ou une autre période.")
            
            // Act : agir
            // « Tous types », « ≥ 30 min » retirée ; le même tri ne recharge pas
            await viewModel.select(type: nil)
            await viewModel.toggleLongOnly()
            await viewModel.select(sort: .duration)
            
            // Assert : vérifier
            #expect(service.historyCalls.last?.typeID == nil && service.historyCalls.last?.minDuration == nil)
            #expect(service.historyCalls.count == 6)
            #expect(viewModel.emptyMessage == "Choisis une autre période dans le calendrier.")
            
            // Act : agir
            // Aucune séance jamais enregistrée
            service.history = history(activities: [], days: [0, 0, 0, 0, 0, 0, 0], goal: nil)
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.emptyTitle == "Aucune activité pour l'instant" && viewModel.emptyMessage == "Ajoute ta première séance avec le bouton +.")
            
        }
        
        @Test("Une autre semaine s'affiche sous le titre (« Semaine du 7 décembre ») et sur la carte ; le mois et le jour aussi ; « Aujourd'hui » revient ; jamais de jour futur ; la modale surligne la période, nomme « Semaine du 30 novembre au 6 décembre » et résume ses séances")
        func testPeriodAndPicker() async throws {
            
            // Arrange : préparer
            let service = StubActivityService()
            service.history = history(activities: [], days: [], goal: nil)
            let viewModel = ActivitiesViewModel(service: service, calendar: calendar, now: { now })
            await viewModel.load()
            
            // Act : agir
            await viewModel.select(day: date(9), period: .week)
            
            // Assert : vérifier
            #expect(service.historyCalls.last?.day == date(9) && service.historyCalls.last?.period == .week)
            #expect(viewModel.periodTitle == "Semaine du 7 décembre" && viewModel.weekTitle == "Semaine du 7 décembre")
            #expect(viewModel.countText == "0 séance · 0 min")
            #expect(viewModel.bars.filter(\.isHighlighted).map(\.id) == [2])
            
            // Act : agir
            await viewModel.select(day: date(1), period: .day)
            
            // Assert : vérifier
            #expect(viewModel.periodTitle == "Mardi 1er décembre" && viewModel.weekTitle == "Semaine du 30 novembre")
            #expect(viewModel.showsTodayButton)

            // Act : agir
            // Aujourd'hui en mode Jour : le libellé dit déjà « Aujourd'hui », pas de bouton
            await viewModel.select(day: date(16), period: .day)

            // Assert : vérifier
            #expect(viewModel.periodTitle == "Aujourd'hui" && !viewModel.showsTodayButton)
            
            // Act : agir
            // Ce mois-ci, puis un jour futur ramené à aujourd'hui
            await viewModel.select(day: date(10), period: .month)
            
            // Assert : vérifier
            #expect(viewModel.periodTitle == "Ce mois-ci")
            
            // Act : agir
            await viewModel.select(day: date(25), period: .week)
            
            // Assert : vérifier
            #expect(viewModel.day == calendar.startOfDay(for: now) && viewModel.periodTitle == nil)
            
            // Act : agir
            await viewModel.select(day: date(9), period: .week)
            await viewModel.goToToday()
            
            // Assert : vérifier
            #expect(viewModel.periodTitle == nil && viewModel.weekTitle == "Activité de la semaine" && viewModel.period == .week)
            
            // Arrange : préparer
            // Modale : le 2 décembre, semaine du 30 novembre au 6 décembre ; points du mois
            let meals = StubMealService()
            meals.calendarDays = [CalendarDayResponse(date: "2026-12-02", hasMeals: true, hasActivity: true)]
            service.history = history(activities: [activity(running, day: 3, hour: 7, minutes: 45, calories: nil), activity(yoga, day: 2, hour: 7, minutes: 30, calories: nil), activity(running, day: 1, hour: 7, minutes: 20, calories: nil)], days: [], goal: nil)
            let picker = PeriodPickerViewModel(activityService: service, mealService: meals, day: date(2), period: .week, calendar: calendar, now: { now })
            
            // Act : agir
            await picker.load()
            
            // Assert : vérifier
            let days = picker.weeks.flatMap { $0 }.compactMap { $0 }
            #expect(days.filter(\.isInPeriod).map(\.number) == [1, 2, 3, 4, 5, 6])
            #expect(days.first { $0.number == 2 }?.hasMeals == true && days.first { $0.number == 2 }?.isSelected == true)
            #expect(picker.previewTitle == "Semaine du 30 novembre au 6 décembre")
            #expect(picker.previewText == "3 séances · 95 min" && picker.previewTypes == [running, yoga])
            #expect(service.historyCalls.last == .init(day: date(2), period: .week, typeID: nil, minDuration: nil, sort: .dateDesc))
            
            // Act : agir
            await picker.select(period: .month)
            await picker.select(date(25))
            
            // Assert : vérifier
            #expect(picker.previewTitle == "Décembre" && picker.selectedDay == date(2))
            // Le mois surligné s'arrête à aujourd'hui (le 16)
            #expect(picker.weeks.flatMap { $0 }.compactMap { $0 }.filter(\.isInPeriod).map(\.number) == Array(1...16))
            
            // Act : agir
            await picker.select(date(8))
            await picker.select(period: .week)
            
            // Assert : vérifier
            #expect(picker.previewTitle == "Semaine du 7 au 13 décembre")
            
        }
        
        @Test("Une erreur réseau affiche un message et « Réessayer » recharge ; après minuit, l'écran suit le nouveau jour ; deux puces touchées vite : la dernière gagne")
        func testErrorMidnightAndQuickSelections() async throws {
            
            // Arrange : préparer
            let service = StubActivityService()
            service.historyError = APIError.unreachable
            let clock = Clock(now)
            let viewModel = ActivitiesViewModel(service: service, calendar: calendar, now: { clock.date })
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .failed(APIError.unreachable.message))
            
            // Act : agir
            service.historyError = nil
            clock.date = date(21, hour: 0)
            await viewModel.load()
            
            // Assert : vérifier
            // Lundi 21 : nouvelle semaine
            #expect(viewModel.loadState == .loaded && service.historyCalls.last?.day == date(21))
            #expect(viewModel.bars.filter(\.isHighlighted).map(\.id) == [0])
            
            // Arrange : préparer
            // Le yoga répond lentement, la course tout de suite
            service.delays = [.zero, .zero, .milliseconds(300), .zero]
            service.historyFor = { call in
                
                history(activities: call.typeID == yoga.id ? [activity(yoga, day: 14, hour: 7, minutes: 30, calories: nil)] : [], days: [], goal: nil)
                
            }
            
            // Act : agir
            async let slow: Void = viewModel.select(type: yoga.id)
            try await Task.sleep(for: .milliseconds(50))
            await viewModel.select(type: running.id)
            await slow
            
            // Assert : vérifier
            // La réponse du yoga, arrivée en dernier, est ignorée
            #expect(viewModel.typeID == running.id && viewModel.activities.isEmpty)
            
        }
        
        @Test("Une session expirée au chargement ramène à la connexion (jeton effacé) ; la demande porte le jour, la période, le fuseau et le tri")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service des activités sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = ActivitiesViewModel(service: ActivityService(apiClient: client))
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            // Act : agir
            await viewModel.load()
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // GET /main/activities?date=…&period=week&tz=…&sort=date_desc avec le jeton, sans filtre, puis retour à la connexion
            let request = try #require(StubURLProtocol.lastRequest)
            let items = URLComponents(url: try #require(request.url), resolvingAgainstBaseURL: false)?.queryItems ?? []
            #expect(request.httpMethod == "GET" && request.url?.path == "/main/activities")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(items.first { $0.name == "date" }?.value?.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil)
            #expect(items.first { $0.name == "period" }?.value == "week" && items.first { $0.name == "sort" }?.value == "date_desc")
            #expect(items.first { $0.name == "tz" }?.value == TimeZone.current.identifier)
            #expect(!items.contains { $0.name == "type" || $0.name == "minDuration" })
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
    }
}

extension NetworkTests.IosActivityHistoryTests {
    
    //MARK: F18(consulter l'historique des activités) helpers
    
    //Jour de décembre 2026 à Paris (minuit par défaut)
    private func date(_ day: Int, hour: Int = 0) -> Date {
        
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
        
    }
    
    //Séance d'un type, un jour de décembre à une heure donnée
    private func activity(_ type: ActivityTypeResponse, day: Int, hour: Int, minutes: Int, calories: Int?) -> ActivityResponse {
        
        ActivityResponse(id: UUID(), activityType: type, performedAt: date(day, hour: hour), durationMin: minutes, burnedCalories: calories)
        
    }
    
    //Historique : la liste, son résumé, les minutes de la semaine du 14 décembre et l'objectif
    private func history(activities: [ActivityResponse], days: [Int], goal: WeekGoal?, usedTypes: [ActivityTypeResponse]? = nil) -> ActivityHistoryResponse {
        
        let week = days.enumerated().map { ActivityDayMinutes(date: String(format: "2026-12-%02d", 14 + $0.offset), minutes: $0.element) }
        let total = ActivityTotal(sessions: days.isEmpty ? activities.count : 3, minutes: days.reduce(0, +))
        
        return ActivityHistoryResponse(
            activities: activities,
            summary: ActivityTotal(sessions: activities.count, minutes: activities.map(\.durationMin).reduce(0, +)),
            week: ActivityWeek(start: "2026-12-14", days: week, total: days.isEmpty ? .zero : total, goal: goal),
            usedTypes: usedTypes ?? Array(Set(activities.map(\.activityType))).sorted { $0.name < $1.name }
        )
        
    }
    
}
