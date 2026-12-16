// Tests de la story ios-history-period (F20) : semaine à l'ouverture (5 graphiques), mois et plage choisie, jour touché, période vide et réponse dépassée, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F20 · ios-history-period : écran Historique", .serialized)
    struct IosHistoryTests {
        
        // Jeudi 17 décembre 2026, 10 h à Paris (semaine du lundi 14 au dimanche 20)
        private static let calendar: Calendar = {
            
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            calendar.firstWeekday = 2
            
            return calendar
            
        }()
        
        private static let now = date(2026, 12, 17, hour: 10)
        private static let monday = date(2026, 12, 14)
        private static let goal = SummaryResponse.Goal(dailyCalories: 1920, proteinG: 130, carbsG: 200, fatG: 60, weeklySessions: 4, weeklyActiveMinutes: 180, weeklyBurnedCalories: 1500)
        
        @Test("À l'ouverture : la semaine en cours jour par jour ; courbe et cumul jusqu'à aujourd'hui, objectifs (1920 kcal, 180 min ÷ 7 = 26, 1500 kcal au prorata), macros moyennes des jours notés, séances par type")
        func testOpensOnCurrentWeek() async throws {
            
            // Arrange : préparer
            // Lundi yoga, mardi musculation, mercredi rien, jeudi course ; rien après aujourd'hui
            let profile = StubProfileService()
            profile.histories[Self.monday] = Self.week()
            let viewModel = makeViewModel(profile: profile)
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded && !viewModel.isEmpty)
            #expect(profile.historyCalls.map(\.from) == [Self.monday] && profile.historyCalls.map(\.to) == [Self.date(2026, 12, 20)])
            #expect(viewModel.segment == .week && !viewModel.isCalendarActive)
            #expect(viewModel.chartDays.map(\.label) == ["L", "M", "M", "J", "V", "S", "D"])
            #expect(viewModel.chartDays.map(\.isFuture) == [false, false, false, false, true, true, true])
            #expect(viewModel.calorieGoal == [GoalStep(start: 0, end: 6, value: 1920)])
            #expect(viewModel.minutesGoal == [GoalStep(start: 0, end: 6, value: 26)])
            #expect(viewModel.burnedGoal == GoalStep(start: 0, end: 6, value: 1500))
            // Cumul brûlé : 120, 310, 310, 730
            #expect(viewModel.chartDays.prefix(4).map(\.burnedTotal) == [120, 310, 310, 730])
            // Moyenne des 3 jours notés (le mercredi vide ne compte pas)
            #expect(viewModel.macros.map(\.text) == ["78 / 130 g", "182 / 200 g", "49 / 60 g"])
            #expect(viewModel.macrosTitle == "Macros · moyenne par jour" && viewModel.sessionsTitle == "Séances par type")
            #expect(viewModel.typeSlices.map(\.title) == ["Musculation", "Course à pied", "Yoga"])
            #expect(viewModel.typesMinutesText == "135 min" && viewModel.typesSessionsText == "3 séances")
            #expect(viewModel.calorieTooltip == nil)
            
        }
        
        @Test("« Mois » charge le mois (repères 1, 8, 15…) ; une semaine passée choisie dans le calendrier désélectionne Semaine et Mois ; la semaine en cours reprend son segment ; un jour seul se charge seul")
        func testMonthAndChosenRange() async throws {
            
            // Arrange : préparer
            let profile = StubProfileService()
            profile.histories[Self.date(2026, 12, 1)] = Self.empty(from: Self.date(2026, 12, 1), count: 31, withMeals: true)
            profile.histories[Self.date(2026, 11, 9)] = Self.empty(from: Self.date(2026, 11, 9), count: 7, withMeals: true)
            profile.histories[Self.date(2026, 11, 10)] = Self.empty(from: Self.date(2026, 11, 10), count: 1, withMeals: true)
            let viewModel = makeViewModel(profile: profile)
            await viewModel.load()
            
            // Act : agir
            await viewModel.select(range: .month)
            
            // Assert : vérifier
            #expect(profile.historyCalls.last?.from == Self.date(2026, 12, 1) && profile.historyCalls.last?.to == Self.date(2026, 12, 31))
            #expect(viewModel.segment == .month && viewModel.chartDays.count == 31)
            #expect(viewModel.chartDays.filter { !$0.label.isEmpty }.map(\.label) == ["1", "8", "15", "22", "29"])
            
            // Act : agir
            // Semaine du mardi 10 novembre
            await viewModel.select(day: Self.date(2026, 11, 10), period: .week)
            
            // Assert : vérifier
            #expect(profile.historyCalls.last?.from == Self.date(2026, 11, 9) && profile.historyCalls.last?.to == Self.date(2026, 11, 15))
            #expect(viewModel.segment == nil && viewModel.isCalendarActive && viewModel.pickerPeriod == .week)
            
            // Act : agir
            await viewModel.select(day: Self.date(2026, 11, 10), period: .day)
            
            // Assert : vérifier
            #expect(profile.historyCalls.last?.from == Self.date(2026, 11, 10) && profile.historyCalls.last?.to == Self.date(2026, 11, 10))
            #expect(viewModel.chartDays.map(\.label) == ["M"] && viewModel.pickerPeriod == .day)
            
            // Act : agir
            // La semaine d'aujourd'hui choisie dans le calendrier
            await viewModel.select(day: Self.date(2026, 12, 15), period: .week)
            
            // Assert : vérifier
            #expect(viewModel.segment == .week && !viewModel.isCalendarActive)
            #expect(profile.historyCalls.last?.from == Self.monday)
            
        }
        
        @Test("Toucher jeudi : mis en avant partout (bulles, macros et séances du jour), Semaine désélectionnée ; un jour à venir ne se touche pas ; retoucher jeudi ou Semaine revient à la période ; l'objectif qui change fait une marche")
        func testTouchedDay() async throws {
            
            // Arrange : préparer
            // Objectif à 1800 kcal lundi et mardi, à 2000 ensuite
            let profile = StubProfileService()
            profile.histories[Self.monday] = Self.week(changingGoalOn: 2)
            let viewModel = makeViewModel(profile: profile)
            await viewModel.load()
            
            // Act : agir
            viewModel.touch(index: 3)
            
            // Assert : vérifier
            #expect(viewModel.selectedIndex == 3 && viewModel.segment == nil && viewModel.isCalendarActive)
            #expect(viewModel.calorieTooltip == "1060 kcal" && viewModel.minutesTooltip == "45 min" && viewModel.burnedTooltip == "730 kcal")
            #expect(viewModel.macrosTitle == "Macros · jeudi 17" && viewModel.sessionsTitle == "Séances · jeudi 17")
            #expect(viewModel.macros.map(\.text) == ["78 / 130 g", "182 / 200 g", "49 / 60 g"])
            #expect(viewModel.typeSlices.map(\.title) == ["Course à pied"] && viewModel.typesSessionsText == "1 séance")
            #expect(viewModel.calorieGoal == [GoalStep(start: 0, end: 1, value: 1800), GoalStep(start: 2, end: 6, value: 2000)])
            
            // Act : agir
            // Samedi est à venir
            viewModel.touch(index: 5)
            
            // Assert : vérifier
            #expect(viewModel.selectedIndex == 3)
            
            // Act : agir
            viewModel.touch(index: 3)
            
            // Assert : vérifier
            #expect(viewModel.selectedIndex == nil && viewModel.segment == .week)
            
            // Act : agir
            // Lundi touché, puis Semaine : retour à la période, sans nouvelle lecture
            viewModel.touch(index: 0)
            await viewModel.select(range: .week)
            
            // Assert : vérifier
            #expect(viewModel.selectedIndex == nil && viewModel.segment == .week)
            #expect(profile.historyCalls.count == 1)
            
        }
        
        @Test("Période sans repas ni séance : message à la place des graphiques ; erreur : message et « Réessayer » ; la réponse d'une période quittée, arrivée en dernier, est ignorée")
        func testEmptyErrorAndStaleResponse() async throws {
            
            // Arrange : préparer
            // Pendant la lecture de la semaine, on passe au mois
            let profile = StubProfileService()
            profile.histories[Self.monday] = Self.week()
            profile.histories[Self.date(2026, 12, 1)] = Self.empty(from: Self.date(2026, 12, 1), count: 31, withMeals: false)
            let viewModel = makeViewModel(profile: profile)
            profile.whileFetchingHistory = { await viewModel.select(range: .month) }
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            // Le mois, vide, reste affiché : la semaine arrivée ensuite est ignorée
            #expect(viewModel.segment == .month && viewModel.chartDays.count == 31)
            #expect(viewModel.loadState == .loaded && viewModel.isEmpty)
            
            // Act : agir
            profile.historyError = APIError.invalidResponse
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .failed(APIError.invalidResponse.message))
            
        }
        
        @Test("Une session expirée au chargement ramène à la connexion (jeton effacé) ; l'historique est demandé sur /main/me/history avec le premier et le dernier jour et le fuseau")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = HistoryViewModel(profileService: ProfileService(apiClient: client))
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            // Act : agir
            await viewModel.load()
            let request = try #require(StubURLProtocol.lastRequest?.url)
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            let items = URLComponents(url: request, resolvingAgainstBaseURL: false)?.queryItems ?? []
            #expect(request.path == "/main/me/history")
            #expect(items.first { $0.name == "from" }?.value?.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil)
            #expect(items.first { $0.name == "to" }?.value?.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil)
            #expect(items.first { $0.name == "tz" }?.value == TimeZone.current.identifier)
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
    }
}

extension NetworkTests.IosHistoryTests {
    
    //MARK: F20(consulter l'historique) helpers
    
    private func makeViewModel(profile: StubProfileService) -> HistoryViewModel {
        
        HistoryViewModel(profileService: profile, calendar: Self.calendar, now: { Self.now })
        
    }
    
    private static func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
        
    }
    
    private static func text(_ date: Date) -> String {
        
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        
        return String(format: "%04d-%02d-%02d", day.year ?? 0, day.month ?? 0, day.day ?? 0)
        
    }
    
    //Un jour de l'historique : repas (kcal et macros), une séance facultative, l'objectif
    private static func day(_ date: Date, kcal: Double = 0, macros: (Double, Double, Double) = (0, 0, 0), meals: Int = 0, session: (name: String, minutes: Int, kcal: Int)? = nil, goal: SummaryResponse.Goal? = goal) -> HistoryResponse.Day {
        
        HistoryResponse.Day(
            date: text(date),
            consumed: Nutrients(kcal: kcal, protein: macros.0, carbs: macros.1, fat: macros.2),
            meals: meals,
            burnedKcal: session?.kcal ?? 0,
            minutes: session?.minutes ?? 0,
            sessions: session == nil ? 0 : 1,
            types: session.map { [HistoryResponse.TypeTotal(id: UUID(), name: $0.name, minutes: $0.minutes, sessions: 1)] } ?? [],
            goal: goal
        )
        
    }
    
    //Semaine des maquettes : lundi yoga 30 min, mardi musculation 60 min, mercredi vide, jeudi course 45 min ; l'objectif passe à 2000 kcal au rang donné
    private static func week(changingGoalOn change: Int? = nil) -> HistoryResponse {
        
        let kcal: [Double] = [1880, 1950, 0, 1060, 0, 0, 0]
        let macros: [(Double, Double, Double)] = [(80, 180, 50), (76, 184, 48), (0, 0, 0), (78, 182, 49), (0, 0, 0), (0, 0, 0), (0, 0, 0)]
        let sessions: [(name: String, minutes: Int, kcal: Int)?] = [("yoga", 30, 120), ("strength_training", 60, 190), nil, ("running", 45, 420), nil, nil, nil]
        
        return HistoryResponse(days: (0..<7).map { index in
            
            var dayGoal = goal
            
            if let change {
                
                dayGoal = SummaryResponse.Goal(dailyCalories: index < change ? 1800 : 2000, proteinG: 130, carbsG: 200, fatG: 60, weeklySessions: 4, weeklyActiveMinutes: 180, weeklyBurnedCalories: 1500)
                
            }
            
            return day(calendar.date(byAdding: .day, value: index, to: monday)!, kcal: kcal[index], macros: macros[index], meals: kcal[index] > 0 ? 3 : 0, session: sessions[index], goal: dayGoal)
            
        })
        
    }
    
    //Période sans séance ; avec ou sans un repas le premier jour
    private static func empty(from start: Date, count: Int, withMeals: Bool) -> HistoryResponse {
        
        HistoryResponse(days: (0..<count).map { index in
            
            day(calendar.date(byAdding: .day, value: index, to: start)!, kcal: withMeals && index == 0 ? 500 : 0, meals: withMeals && index == 0 ? 1 : 0)
            
        })
        
    }
    
}
