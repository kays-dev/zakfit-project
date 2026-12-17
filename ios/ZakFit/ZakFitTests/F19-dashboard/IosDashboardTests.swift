// Tests de la story ios-dashboard (F19) : cartes du jour et rechargement après un ajout, autre jour et réponse dépassée, sans objectif, encadré du genre (profil partagé), session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F19 · ios-dashboard : écran Résumé", .serialized)
    struct IosDashboardTests {
        
        // Mercredi 16 décembre 2026, 10 h à Paris (semaine du lundi 14 au dimanche 20)
        private static let calendar: Calendar = {
            
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            
            return calendar
            
        }()
        
        private static let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 10))!
        
        @Test("À l'ouverture : « Bonjour Kayla », kcal restantes, anneau (consommé moins brûlé), brûlées, macros, minutes du jour et de la semaine, séances, dernière séance d'un autre jour avec son jour, les 4 repas (vides en « — ») et les séances du jour ; après un ajout qui dépasse l'objectif, « kcal en trop » et l'anneau au-delà d'un tour")
        func testLoadShowsDayCardsMealsAndActivities() async throws {
            
            // Arrange : préparer
            // Synthèse des maquettes, dernière séance lundi soir ; un petit-déjeuner de 420 kcal ; une séance ; des points sur le lundi
            let profile = StubProfileService()
            profile.summary = Self.previewSummary(lastActivityAt: Self.mondayEvening)
            let profileStore = ProfileStore(service: profile)
            try await profileStore.load()
            let meals = StubMealService()
            meals.day = DayMealsResponse(date: Self.now, meals: [Self.meal(.breakfast, kcal: 420)], total: .zero, burnedKcal: 0, goal: nil, remainingKcal: nil)
            meals.calendarDays = [CalendarDayResponse(date: "2026-12-14", hasMeals: true, hasActivity: true)]
            let activities = StubActivityService()
            let session = try #require(PreviewProfileService.summary.lastActivity)
            activities.history = ActivityHistoryResponse(activities: [session], summary: .zero, week: ActivityWeek(start: "2026-12-14", days: [], total: .zero, goal: nil), usedTypes: [])
            let viewModel = makeViewModel(profile: profile, profileStore: profileStore, meals: meals, activities: activities)
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded)
            #expect(viewModel.greeting == "Bonjour Kayla")
            // 1060 kcal consommées moins 410 brûlées, sur 1920 : 34 %
            #expect(viewModel.remainingText == "1270" && viewModel.remainingCaption == "kcal restantes")
            #expect(viewModel.ringText == "34%" && viewModel.burnedText == "410 kcal brûlées")
            #expect(viewModel.macros.map(\.text) == ["56 / 130 g", "139 / 200 g", "18 / 60 g"])
            #expect(viewModel.minutesText == "45" && viewModel.weekMinutesText == "135 / 180 min" && viewModel.weekProgress == 0.75)
            #expect(viewModel.sessionsText == "3 séances sur 4")
            // Séance d'un autre jour : son jour avant l'heure
            #expect(viewModel.lastActivityText == "Course à pied · lun. 18:30")
            #expect(viewModel.mealCards.map(\.mealType) == [.breakfast, .lunch, .dinner, .snack])
            #expect(viewModel.mealCards.map(\.kcalText) == ["420", nil, nil, nil])
            #expect(viewModel.activities.count == 1)
            // Bande : lundi 14 au dimanche 20, mercredi choisi, jeudi et après indisponibles, points du lundi
            #expect(viewModel.weekDays.map(\.number) == [14, 15, 16, 17, 18, 19, 20])
            #expect(viewModel.weekDays.map(\.letter) == ["L", "M", "M", "J", "V", "S", "D"])
            #expect(viewModel.weekDays[2].isSelected && viewModel.weekDays[3].isDisabled)
            #expect(viewModel.weekDays[0].hasMeals && viewModel.weekDays[0].hasActivity)
            // Séances du jour : période jour, plus anciennes d'abord
            #expect(activities.historyCalls.last?.period == .day && activities.historyCalls.last?.sort == .dateAsc)
            
            // Act : agir
            // Un repas ajouté depuis le menu « + » dépasse l'objectif de 192 kcal : l'écran recharge le jour (dataVersion)
            profile.summary = Self.summary(remaining: -192, goal: 1920)
            await viewModel.load()
            
            // Assert : vérifier
            // Nouveaux chiffres, sans relancer l'app ; le contenu reste affiché ; l'anneau fait un tour et 10 % de plus (part en rouge)
            #expect(viewModel.remainingText == "192" && viewModel.remainingCaption == "kcal en trop" && viewModel.loadState == .loaded)
            #expect(viewModel.ringText == "110%" && abs(viewModel.ringProgress - 1.1) < 0.001)
            #expect(profile.summaryDays.count == 2)
            
        }
        
        @Test("Un autre jour de la bande charge sa synthèse ; la réponse d'un jour quitté, arrivée en dernier, est ignorée ; l'ajout n'est proposé qu'aujourd'hui ; une séance du jour choisi n'affiche que l'heure")
        func testOtherDayIgnoresStaleResponse() async throws {
            
            // Arrange : préparer
            // Pendant la lecture d'aujourd'hui, on choisit lundi ; la réponse d'aujourd'hui arrive ensuite, périmée
            let profile = StubProfileService()
            profile.summary = Self.previewSummary(lastActivityAt: Self.mondayEvening)
            let profileStore = ProfileStore(service: profile)
            let viewModel = makeViewModel(profile: profile, profileStore: profileStore, meals: StubMealService(), activities: StubActivityService())
            let monday = try #require(Self.calendar.date(from: DateComponents(year: 2026, month: 12, day: 14)))
            profile.whileFetchingSummary = {
                
                await viewModel.select(day: monday)
                profile.summary = Self.summary(remaining: 999, goal: 1800)
                
            }
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            // Lundi affiché avec sa synthèse (1270 restantes), pas celle d'aujourd'hui
            #expect(profile.summaryDays == [Self.calendar.startOfDay(for: Self.now), monday])
            #expect(Self.calendar.isDate(viewModel.day, inSameDayAs: monday))
            #expect(viewModel.remainingText == "1270")
            #expect(viewModel.weekDays[0].isSelected && !viewModel.showsGoalBanner)
            // La dernière séance est de ce jour-là : l'heure seule
            #expect(viewModel.lastActivityText == "Course à pied · 18:30")
            
        }
        
        @Test("Sans objectif ce jour-là : kcal consommées et brûlées, « — » dans l'anneau, encadré « Aucun objectif calorique » ; semaine sans objectif ni séance, ligne « Dernière séance » masquée")
        func testWithoutGoal() async throws {
            
            // Arrange : préparer
            let profile = StubProfileService()
            profile.summary = Self.summary(remaining: nil, goal: nil, consumedKcal: 1240.4, burned: 410)
            let viewModel = makeViewModel(profile: profile, profileStore: ProfileStore(service: profile), meals: StubMealService(), activities: StubActivityService())
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(!viewModel.hasGoal && viewModel.showsGoalBanner)
            #expect(viewModel.remainingText == "1240" && viewModel.remainingCaption == "kcal consommées" && viewModel.burnedText == "410 kcal brûlées")
            #expect(viewModel.ringText == "—")
            #expect(viewModel.ringProgress == 0)
            #expect(viewModel.macros.map(\.text) == ["0 g", "0 g", "0 g"])
            #expect(viewModel.weekMinutesText == "0 min" && viewModel.weekProgress == 0 && viewModel.sessionsText == "0 séance")
            #expect(viewModel.lastActivityText == nil)
            
        }
        
        @Test("Genre « non précisé » : l'encadré s'affiche ; la croix le masque pour toujours (ce compte seulement), même si le profil arrive après le Résumé ; un genre choisi dans le Profil le fait disparaître")
        func testGenderBannerDismissedForever() async throws {
            
            // Arrange : préparer
            // Un réglage de l'iPhone vierge ; Kayla au genre non précisé
            let defaults = try #require(UserDefaults(suiteName: "IosDashboardTests"))
            defaults.removePersistentDomain(forName: "IosDashboardTests")
            var kayla = PreviewProfileService.kayla
            kayla.gender = .unspecified
            let service = StubProfileService(profile: kayla)
            let profileStore = ProfileStore(service: service)
            try await profileStore.load()
            let viewModel = makeViewModel(profile: service, profileStore: profileStore, meals: StubMealService(), activities: StubActivityService(), defaults: defaults)
            await viewModel.load()
            #expect(viewModel.showsGenderBanner)
            
            // Act : agir
            viewModel.dismissGenderBanner()
            
            // Assert : vérifier
            #expect(!viewModel.showsGenderBanner)
            // Reconnexion : le Résumé se charge avant le profil, puis le profil arrive ; l'encadré reste masqué
            let reconnected = ProfileStore(service: service)
            let afterLogIn = makeViewModel(profile: service, profileStore: reconnected, meals: StubMealService(), activities: StubActivityService(), defaults: defaults)
            await afterLogIn.load()
            try await reconnected.load()
            #expect(!afterLogIn.showsGenderBanner)
            // Un autre compte au genre non précisé le voit encore
            let noah = UserResponse(id: UUID(), firstName: "Noah", lastName: "Martin", email: "noah@zakfit.app", birthDate: kayla.birthDate, gender: .unspecified, heightCm: 180, weightKg: 75, activityLevel: .active, healthGoal: .maintain, dietaryRestriction: .noRestriction, nutritionPlan: nil)
            let noahService = StubProfileService(profile: noah)
            let noahStore = ProfileStore(service: noahService)
            try await noahStore.load()
            let other = makeViewModel(profile: noahService, profileStore: noahStore, meals: StubMealService(), activities: StubActivityService(), defaults: defaults)
            #expect(other.showsGenderBanner)
            
            // Act : agir
            // Noah choisit son genre dans le Profil, qui lit le même store (ADR-0023)
            let noahProfile = ProfileViewModel(store: noahStore)
            await noahProfile.load()
            noahProfile.gender = .male
            await noahProfile.save()
            
            // Assert : vérifier
            // Le Résumé voit le genre sans rappeler /me : plus d'encadré
            #expect(noahStore.profile?.gender == .male && !other.showsGenderBanner)
            #expect(noahService.updateCalls.count == 1)
            defaults.removePersistentDomain(forName: "IosDashboardTests")
                
        }
        
        @Test("Une session expirée au chargement ramène à la connexion (jeton effacé) ; la synthèse est demandée sur /main/me/summary avec le jour et le fuseau")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, les vrais services sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let profileStore = ProfileStore(service: ProfileService(apiClient: client))
            let summaryRequest = try await summaryRequestURL(service: ProfileService(apiClient: client))
            let viewModel = SummaryViewModel(profileStore: profileStore, profileService: ProfileService(apiClient: client), mealService: MealService(apiClient: client), foodService: StubFoodService(), activityService: ActivityService(apiClient: client))
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            // Act : agir
            await viewModel.load()
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            let items = URLComponents(url: summaryRequest, resolvingAgainstBaseURL: false)?.queryItems ?? []
            #expect(summaryRequest.path == "/main/me/summary")
            #expect(items.first { $0.name == "date" }?.value?.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil)
            #expect(items.first { $0.name == "tz" }?.value == TimeZone.current.identifier)
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
    }
}

extension NetworkTests.IosDashboardTests {
    
    //MARK: F19(consulter le tableau de bord) helpers
    
    private func makeViewModel(profile: StubProfileService, profileStore: ProfileStore, meals: StubMealService, activities: StubActivityService, defaults: UserDefaults = UserDefaults(suiteName: "IosDashboardTestsDefault") ?? .standard) -> SummaryViewModel {
        
        SummaryViewModel(profileStore: profileStore, profileService: profile, mealService: meals, foodService: StubFoodService(), activityService: activities, defaults: defaults, calendar: Self.calendar, now: { Self.now })
        
    }
    
    // Repas d'un type avec une ligne de ce total
    private static func meal(_ type: MealType, kcal: Double) -> MealResponse {
        
        let nutrients = Nutrients(kcal: kcal, protein: 0, carbs: 0, fat: 0)
        let item = MealItemResponse(foodMeasureId: UUID(), foodId: UUID(), foodName: "Porridge", unit: "g", gramsPerUnit: 1, quantity: 300, nutrients: nutrients)
        
        return MealResponse(id: UUID(), mealType: type, items: [item], total: nutrients)
        
    }
    
    // Lundi 14 décembre, 18 h 30 à Paris
    private static let mondayEvening = calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 18, minute: 30))!
    
    // Synthèse des maquettes, dernière séance à l'heure donnée
    private static func previewSummary(lastActivityAt date: Date) -> SummaryResponse {
        
        let preview = PreviewProfileService.summary
        let activity = preview.lastActivity.map { ActivityResponse(id: $0.id, activityType: $0.activityType, performedAt: date, durationMin: $0.durationMin, burnedCalories: $0.burnedCalories) }
        
        return SummaryResponse(date: now, consumed: preview.consumed, burnedKcal: preview.burnedKcal, minutes: preview.minutes, goal: preview.goal, remainingKcal: preview.remainingKcal, week: preview.week, lastActivity: activity)
        
    }
    
    // Synthèse sans séance, avec ou sans objectif
    private static func summary(remaining: Double?, goal: Int?, consumedKcal: Double = 0, burned: Int = 0) -> SummaryResponse {
        
        SummaryResponse(date: now, consumed: Nutrients(kcal: consumedKcal, protein: 0, carbs: 0, fat: 0), burnedKcal: burned, minutes: 0, goal: goal.map { SummaryResponse.Goal(dailyCalories: $0, proteinG: nil, carbsG: nil, fatG: nil, weeklySessions: nil, weeklyActiveMinutes: nil, weeklyBurnedCalories: nil) }, remainingKcal: remaining, week: SummaryResponse.Week(sessions: 0, minutes: 0, burnedKcal: 0), lastActivity: nil)
        
    }
    
    // Requête envoyée par le service pour la synthèse (le faux réseau répond 200 sans corps lisible : seule la requête compte)
    private func summaryRequestURL(service: ProfileService) async throws -> URL {
        
        StubURLProtocol.result = .success(200)
        StubURLProtocol.body = Data("{}".utf8)
        _ = try? await service.fetchSummary(day: Self.now)
        
        return try #require(StubURLProtocol.lastRequest?.url)
        
    }
    
}
