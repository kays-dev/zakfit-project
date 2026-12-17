// Tests de la story ios-history-day (F34) : jour seul choisi dans le calendrier (calories par repas, minutes et cumul brûlé heure par heure), heures à venir, repas ou heure touché, jour vide, erreur et réponse dépassée, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F34 · ios-history-day : Historique d'un jour seul", .serialized)
    struct IosHistoryDayTests {
        
        // Jeudi 17 décembre 2026, 10 h à Paris ; la veille, mercredi 16, est un jour passé en entier
        private static let calendar: Calendar = {
            
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            calendar.firstWeekday = 2
            
            return calendar
            
        }()
        
        private static let now = date(2026, 12, 17, hour: 10)
        private static let wednesday = date(2026, 12, 16)
        private static let today = date(2026, 12, 17)
        private static let goal = SummaryResponse.Goal(dailyCalories: 2100, proteinG: 130, carbsG: 200, fatG: 60, weeklySessions: 4, weeklyActiveMinutes: 180, weeklyBurnedCalories: 1500)
        
        @Test("Mercredi choisi dans le calendrier : totaux, repas et séances du jour lus ensemble ; calories par type de repas (total face à l'objectif du jour) ; minutes réparties sur les heures couvertes (18 h 30 pendant 45 min : 30 à 18 h, 15 à 19 h ; après minuit, le reste à 23 h) ; cumul brûlé au prorata ; un jour de changement d'heure garde l'heure de l'iPhone")
        func testDayChosenInCalendar() async throws {
            
            // Arrange : préparer
            // Petit-déjeuner 420, déjeuner 680, dîner 540 ; course à 18 h 30 (45 min, 420 kcal), yoga à 23 h 30 (60 min, 120 kcal)
            let (profile, meals, activities) = Self.services()
            let viewModel = makeViewModel(profile: profile, meals: meals, activities: activities)
            
            // Act : agir
            await viewModel.select(day: Self.wednesday, period: .day)
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded && viewModel.isSingleDay && viewModel.isCalendarActive)
            #expect(profile.historyCalls.last?.from == Self.wednesday && profile.historyCalls.last?.to == Self.wednesday)
            #expect(meals.dayCalls.last?.day == Self.wednesday && meals.dayCalls.last?.mealType == nil)
            #expect(activities.historyCalls.last?.day == Self.wednesday && activities.historyCalls.last?.period == .day)
            #expect(viewModel.mealPoints.map(\.kcal) == [420, 680, 540, 0])
            #expect(viewModel.mealPoints.map(\.icon) == [.sunrise, .sun, .moonStar, .cookie])
            #expect(viewModel.mealPoints.map(viewModel.mealValue) == ["420 kcal", "680 kcal", "540 kcal", nil])
            #expect(viewModel.mealTotalText == "Total 1640 / 2100 kcal")
            #expect(viewModel.hourPoints.count == 24 && viewModel.hourPoints.filter { !$0.label.isEmpty }.map(\.label) == ["0 h", "6 h", "12 h", "18 h"])
            #expect(viewModel.hourPoints.allSatisfy { !$0.isFuture })
            #expect(viewModel.hourPoints[18].minutes == 30 && viewModel.hourPoints[19].minutes == 15 && viewModel.hourPoints[23].minutes == 60)
            // Course : 280 kcal à 18 h, 140 à 19 h ; yoga : 120 à 23 h
            #expect(viewModel.hourPoints[18].burnedTotal == 280 && viewModel.hourPoints[22].burnedTotal == 420 && viewModel.hourPoints[23].burnedTotal == 540)
            #expect(viewModel.hourScale == [0, 15, 30, 45, 60])
            #expect(viewModel.macrosTitle == "Macros du jour" && viewModel.sessionsTitle == "Séances par type")
            
            // Act : agir
            // Dimanche 29 mars 2026, passage à l'heure d'été (2 h → 3 h) : séance à 3 h 30
            let springDay = Self.date(2026, 3, 29)
            profile.histories[springDay] = HistoryResponse(days: [Self.day(springDay, kcal: 0, meals: 0, sessions: 1)])
            activities.history = Self.sessions(on: springDay, [(hour: 3, minute: 30, duration: 30, kcal: 90)])
            await viewModel.select(day: springDay, period: .day)
            
            // Assert : vérifier
            #expect(viewModel.hourPoints[3].minutes == 30 && viewModel.hourPoints[2].minutes == 0)
            
        }
        
        @Test("Aujourd'hui : rien après l'heure actuelle (courbe arrêtée, heure à venir intouchable) ; objectif du jour = objectif de la semaine ÷ 7 ; deux séances qui se recouvrent font plus de 60 min dans l'heure ; heure touchée sur les minutes et le cumul (bulles, VoiceOver), retouchée : retour au jour")
        func testTodayAndTouchedHour() async throws {
            
            // Arrange : préparer
            // Séances de 8 h à 8 h 30 (150 kcal) et de 8 h à 9 h (300 kcal), notées ensemble
            let (profile, meals, activities) = Self.services(on: Self.today, sessions: [(hour: 8, minute: 0, duration: 30, kcal: 150), (hour: 8, minute: 0, duration: 60, kcal: 300)])
            let viewModel = makeViewModel(profile: profile, meals: meals, activities: activities)
            await viewModel.select(day: Self.now, period: .day)
            
            // Act : agir
            viewModel.touchHour(index: 11)
            
            // Assert : vérifier
            #expect(viewModel.selectedHour == nil)
            
            // Act : agir
            viewModel.touchHour(index: 8)
            
            // Assert : vérifier
            #expect(viewModel.periodTitle == "Aujourd'hui")
            #expect(viewModel.hourPoints.map(\.isFuture) == Array(repeating: false, count: 11) + Array(repeating: true, count: 13))
            #expect(viewModel.hourPoints[10].burnedTotal == 450)
            // 1500 kcal par semaine ÷ 7 = 214
            #expect(viewModel.dayBurnedGoal == GoalStep(start: 0, end: 23, value: 214))
            #expect(viewModel.selectedHour == 8)
            #expect(viewModel.hourMinutesTooltip == "90 min" && viewModel.hourBurnedTooltip == "450 kcal")
            #expect(viewModel.hourMinutesAccessibilityValue == "8 h, 90 minutes")
            #expect(viewModel.hourBurnedAccessibilityValue == "8 h, 450 kcal depuis minuit, objectif 214")
            #expect(viewModel.hourAnnouncement == "8 h, 90 min" && viewModel.mealAnnouncement == nil)
            
            // Act : agir
            viewModel.touchHour(index: 8)
            
            // Assert : vérifier
            #expect(viewModel.selectedHour == nil && viewModel.hourMinutesAccessibilityValue == "Aucune heure choisie")
            
        }
        
        @Test("Jour sans objectif : total sans objectif, pas d'objectif du cumul ; repas touché : mis en avant et lu par VoiceOver ; balayer passe au repas suivant ; retoucher revient au jour ; sans repas touché, VoiceOver lit chaque repas noté")
        func testTouchedMeal() async throws {
            
            // Arrange : préparer
            // Aucun objectif ce jour-là
            let (profile, meals, activities) = Self.services(goal: nil)
            let viewModel = makeViewModel(profile: profile, meals: meals, activities: activities)
            await viewModel.select(day: Self.wednesday, period: .day)
            
            // Assert : vérifier
            #expect(viewModel.mealTotalText == "Total 1640 kcal" && viewModel.dayBurnedGoal == nil)
            #expect(viewModel.mealAccessibilityValue == "Petit-déjeuner, 420 kcal ; Déjeuner, 680 kcal ; Dîner, 540 kcal")
            
            // Act : agir
            viewModel.touchMeal(index: 1)
            
            // Assert : vérifier
            #expect(viewModel.selectedMeal == 1 && viewModel.mealAccessibilityValue == "Déjeuner, 680 kcal")
            #expect(viewModel.mealAnnouncement == "Déjeuner, 680 kcal" && viewModel.hourAnnouncement == nil)
            
            // Act : agir
            viewModel.touchAdjacentMeal(forward: true)
            
            // Assert : vérifier
            #expect(viewModel.selectedMeal == 2)
            
            // Act : agir
            viewModel.touchMeal(index: 2)
            
            // Assert : vérifier
            #expect(viewModel.selectedMeal == nil)
            
        }
        
        @Test("Jour vide : message ; une erreur des repas ou des séances affiche son message, « Réessayer » recharge ; la réponse d'un jour quitté est ignorée ; « Cette semaine » revient à la semaine sans repas ni heure touchés")
        func testEmptyErrorStaleAndBackToWeek() async throws {
            
            // Arrange : préparer
            // Mardi 15 vide ; mercredi 16 noté
            let (profile, meals, activities) = Self.services()
            profile.histories[Self.date(2026, 12, 15)] = HistoryResponse(days: [Self.day(Self.date(2026, 12, 15), kcal: 0, meals: 0, sessions: 0)])
            profile.histories[Self.date(2026, 12, 14)] = HistoryResponse(days: (0..<7).map { Self.day(Self.date(2026, 12, 14 + $0), kcal: 0, meals: 0, sessions: 0) })
            let viewModel = makeViewModel(profile: profile, meals: meals, activities: activities)
            meals.dayFor = { _, _ in DayMealsResponse(date: Self.date(2026, 12, 15), meals: [], total: .zero, burnedKcal: 0, goal: nil, remainingKcal: nil) }
            
            // Act : agir
            await viewModel.select(day: Self.date(2026, 12, 15), period: .day)
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded && viewModel.isEmpty)
            
            // Act : agir
            meals.dayFor = nil
            meals.dayError = APIError.invalidResponse
            await viewModel.select(day: Self.wednesday, period: .day)
            
            // Assert : vérifier
            #expect(viewModel.loadState == .failed(APIError.invalidResponse.message))
            
            // Act : agir
            // Puis les séances en erreur
            meals.dayError = nil
            activities.historyError = APIError.invalidResponse
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .failed(APIError.invalidResponse.message))
            
            // Act : agir
            // « Réessayer »
            activities.historyError = nil
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded && viewModel.mealPoints.map(\.kcal) == [420, 680, 540, 0])
            
            // Act : agir
            // Heure touchée ; pendant une relecture du mercredi, « Cette semaine » : la réponse du mercredi est ignorée
            viewModel.touchHour(index: 18)
            profile.whileFetchingHistory = { await viewModel.goToCurrentWeek() }
            await viewModel.load()
            
            // Assert : vérifier
            #expect(!viewModel.isSingleDay && viewModel.periodTitle == "Cette semaine")
            #expect(viewModel.meals.isEmpty && viewModel.activities.isEmpty)
            #expect(viewModel.selectedHour == nil && viewModel.selectedMeal == nil)
            
        }
        
        @Test("Une session expirée pendant la lecture d'un jour ramène à la connexion (jeton effacé)")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, les vrais services sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = HistoryViewModel(profileService: ProfileService(apiClient: client), mealService: MealService(apiClient: client), activityService: ActivityService(apiClient: client), calendar: Self.calendar, now: { Self.now })
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            // Act : agir
            await viewModel.select(day: Self.wednesday, period: .day)
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            #expect(viewModel.loadState != .loaded)
            
        }
        
    }
}

extension NetworkTests.IosHistoryDayTests {
    
    //MARK: F34(historique d'un jour seul) helpers
    
    private func makeViewModel(profile: StubProfileService, meals: StubMealService, activities: StubActivityService) -> HistoryViewModel {
        
        HistoryViewModel(profileService: profile, mealService: meals, activityService: activities, calendar: Self.calendar, now: { Self.now })
        
    }
    
    private static func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0, minute: Int = 0) -> Date {
        
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
        
    }
    
    private static func text(_ date: Date) -> String {
        
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        
        return String(format: "%04d-%02d-%02d", day.year ?? 0, day.month ?? 0, day.day ?? 0)
        
    }
    
    //Totaux d'un jour : kcal, nombre de repas et de séances, objectif du jour
    private static func day(_ date: Date, kcal: Double, meals: Int, sessions: Int, goal: SummaryResponse.Goal? = goal) -> HistoryResponse.Day {
        
        HistoryResponse.Day(date: text(date), consumed: Nutrients(kcal: kcal, protein: 0, carbs: 0, fat: 0), meals: meals, burnedKcal: 0, minutes: 0, sessions: sessions, types: [], goal: goal)
        
    }
    
    //Services du jour choisi : totaux, repas (petit-déjeuner 420, déjeuner 680, dîner 540), séances données (par défaut : course à 18 h 30, yoga à 23 h 30)
    private static func services(on date: Date = wednesday, sessions: [(hour: Int, minute: Int, duration: Int, kcal: Int)] = [(18, 30, 45, 420), (23, 30, 60, 120)], goal: SummaryResponse.Goal? = goal) -> (StubProfileService, StubMealService, StubActivityService) {
        
        let profile = StubProfileService()
        profile.histories[date] = HistoryResponse(days: [day(date, kcal: 1640, meals: 3, sessions: sessions.count, goal: goal)])
        
        let meals = StubMealService()
        meals.day = DayMealsResponse(date: date, meals: [
            MealResponse(id: UUID(), mealType: .breakfast, total: Nutrients(kcal: 420, protein: 0, carbs: 0, fat: 0)),
            MealResponse(id: UUID(), mealType: .lunch, total: Nutrients(kcal: 680, protein: 0, carbs: 0, fat: 0)),
            MealResponse(id: UUID(), mealType: .dinner, total: Nutrients(kcal: 540, protein: 0, carbs: 0, fat: 0))
        ], total: Nutrients(kcal: 1640, protein: 0, carbs: 0, fat: 0), burnedKcal: 0, goal: nil, remainingKcal: nil)
        
        let activities = StubActivityService()
        activities.history = Self.sessions(on: date, sessions)
        
        return (profile, meals, activities)
        
    }
    
    //Séances de course d'un jour, à l'heure de l'iPhone
    private static func sessions(on date: Date, _ sessions: [(hour: Int, minute: Int, duration: Int, kcal: Int)]) -> ActivityHistoryResponse {
        
        let running = ActivityTypeResponse(id: UUID(), name: "running")
        let start = calendar.dateComponents([.year, .month, .day], from: date)
        
        return ActivityHistoryResponse(activities: sessions.map { session in
            
            ActivityResponse(id: UUID(), activityType: running, performedAt: Self.date(start.year!, start.month!, start.day!, hour: session.hour, minute: session.minute), durationMin: session.duration, burnedCalories: session.kcal)
            
        }, summary: .zero, week: ActivityWeek(start: "2026-12-14", days: [], total: .zero, goal: nil), usedTypes: [])
        
    }
    
}
