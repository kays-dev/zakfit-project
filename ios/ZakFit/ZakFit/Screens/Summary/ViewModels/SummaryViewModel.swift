// Résumé : jour choisi (aujourd'hui par défaut), synthèse du jour et de sa semaine, repas et séances du jour, bande des jours, encadré du genre.

import Foundation
import Observation

@MainActor
@Observable
final class SummaryViewModel {
    
    // États de l'écran : chargement, erreur (avec « Réessayer »), contenu
    enum LoadState: Equatable {
        
        case loading
        case failed(String)
        case loaded
            
    }
    
    // Carte courte d'un repas : type, total en kcal ou « — » s'il est vide, ses aliments (F35)
    struct MealCardItem: Identifiable {
        
        let mealType: MealType
        let kcalText: String?
        // nil : repas vide
        let meal: MealResponse?
        
        var id: MealType { mealType }
        
        var items: [MealItemResponse] { meal?.items ?? [] }
        
    }
    
    // MARK: - État
    private(set) var loadState: LoadState = .loading
    private(set) var day: Date
    // Aucun jour choisi : l'écran suit aujourd'hui, même après minuit
    private(set) var followsToday = true
    // Comptes dont l'encadré du genre vient d'être masqué (le choix est aussi gardé sur l'iPhone)
    private var dismissedBannerAccounts: Set<UUID> = []
    
    // MARK: - Données
    private(set) var summary: SummaryResponse?
    private(set) var meals: [MealResponse] = []
    private(set) var activities: [ActivityResponse] = []
    private(set) var markedDays: [String: CalendarDayResponse] = [:]
    
    private let profileStore: ProfileStore
    private let profileService: any ProfileServicing
    private let mealService: any MealServicing
    private let activityService: any ActivityServicing
    // Fiche d'un aliment touché (F35) : la même que dans Repas
    let editor: MealLineEditor
    private let defaults: UserDefaults
    private let calendar: Calendar
    private let now: () -> Date
    
    init(profileStore: ProfileStore, profileService: any ProfileServicing, mealService: any MealServicing, foodService: any FoodServicing, activityService: any ActivityServicing, defaults: UserDefaults = .standard, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        
        self.profileStore = profileStore
        self.profileService = profileService
        self.mealService = mealService
        self.activityService = activityService
        editor = MealLineEditor(service: mealService, foodService: foodService)
        self.defaults = defaults
        self.calendar = calendar
        self.now = now
        day = calendar.startOfDay(for: now())
        editor.reload = { [weak self] in await self?.load() }
        
    }
    
    // MARK: - Sortie pour affichage
    
    // « Bonjour Kayla » ; « Bonjour » tant que le profil n'est pas chargé
    var greeting: String {
        
        profileStore.profile.map { "Bonjour \($0.firstName)" } ?? "Bonjour"
        
    }
    
    // Genre « non précisé » et encadré jamais masqué par ce compte ; relu à chaque affichage (le profil peut arriver après le chargement)
    var showsGenderBanner: Bool {
        
        guard let profile = profileStore.profile, profile.gender == .unspecified else { return false }
        
        return !dismissedBannerAccounts.contains(profile.id) && !defaults.bool(forKey: Self.bannerKey(for: profile.id))
        
    }
    
    var isToday: Bool {
        
        calendar.isDate(day, inSameDayAs: now())
        
    }
    
    // Objectif du jour pour l'anneau de la fiche d'un aliment
    var dailyCalories: Int? {
        
        summary?.goal?.dailyCalories
        
    }
    
    // Bande des jours : la semaine du jour choisi
    var weekDays: [CalendarDay] {
        
        MonthGrid.week(of: day, today: now(), markedDays: markedDays, calendar: calendar)
        
    }
    
    var hasGoal: Bool {
        
        summary?.goal != nil
        
    }
    
    // Encadré « objectif calorique » : aujourd'hui sans objectif (un objectif défini ne vaut qu'à partir d'aujourd'hui)
    var showsGoalBanner: Bool {
        
        summary != nil && !hasGoal && isToday
        
    }
    
    // Grand chiffre : le restant, jamais négatif (dépassé : « kcal en trop ») ; sans objectif, le consommé
    var remainingText: String {
        
        guard let summary else { return "—" }
        
        return "\(abs(Int((summary.remainingKcal ?? summary.consumed.kcal).rounded())))"
        
    }
    
    var remainingCaption: String {
        
        guard hasGoal else { return "kcal consommées" }
        
        return (summary?.remainingKcal ?? 0).rounded() < 0 ? "kcal en trop" : "kcal restantes"
        
    }
    
    var burnedText: String {
        
        "\(summary?.burnedKcal ?? 0) kcal brûlées"
        
    }
    
    // Part de l'objectif atteinte : (consommé − brûlé) / objectif, soit (objectif − restant) / objectif ; nil sans objectif
    private var goalShare: Double? {
        
        guard let summary, let goal = summary.goal, goal.dailyCalories > 0, let remaining = summary.remainingKcal else { return nil }
        
        return max((Double(goal.dailyCalories) - remaining) / Double(goal.dailyCalories), 0)
        
    }
    
    // Arc de l'anneau : au-delà de 1, l'objectif est dépassé (tour en plus en rouge, au plus un tour)
    var ringProgress: Double {
        
        min(goalShare ?? 0, 2)
        
    }
    
    // « 34% » au centre de l'anneau (« 110% » au-delà) ; « — » sans objectif
    var ringText: String {
        
        goalShare.map { "\(Int(($0 * 100).rounded()))%" } ?? "—"
        
    }
    
    var macros: [DayMacro] {
        
        let consumed = summary?.consumed ?? .zero
        let goal = summary?.goal
        
        return [
            DayMacro(title: "Protéines", grams: consumed.protein, goal: goal?.proteinG),
            DayMacro(title: "Glucides", grams: consumed.carbs, goal: goal?.carbsG),
            DayMacro(title: "Lipides", grams: consumed.fat, goal: goal?.fatG)
        ]
        
    }
    
    var minutesText: String {
        
        "\(summary?.minutes ?? 0)"
        
    }
    
    // « 135 / 180 min », « 135 min » sans objectif de minutes
    var weekMinutesText: String {
        
        let minutes = summary?.week.minutes ?? 0
        
        return summary?.goal?.weeklyActiveMinutes.map { "\(minutes) / \($0) min" } ?? "\(minutes) min"
        
    }
    
    // Barre « Cette semaine » : part de l'objectif de minutes (vide sans objectif)
    var weekProgress: Double {
        
        guard let summary, let goal = summary.goal?.weeklyActiveMinutes, goal > 0 else { return 0 }
        
        return min(Double(summary.week.minutes) / Double(goal), 1)
        
    }
    
    // « 3 séances sur 4 », « 1 séance » sans objectif de séances
    var sessionsText: String {
        
        let sessions = summary?.week.sessions ?? 0
        let noun = sessions > 1 ? "séances" : "séance"
        
        return summary?.goal?.weeklySessions.map { "\(sessions) \(noun) sur \($0)" } ?? "\(sessions) \(noun)"
        
    }
    
    // « Course à pied · 18:30 » le jour choisi, « Course à pied · lun. 18:30 » un autre jour ; nil sans séance cette semaine (ligne masquée)
    var lastActivityText: String? {
        
        guard let activity = summary?.lastActivity else { return nil }
        
        let time = Self.timeText(activity.performedAt, calendar: calendar)
        let when = calendar.isDate(activity.performedAt, inSameDayAs: day) ? time : "\(Self.weekdayText(activity.performedAt, calendar: calendar)) \(time)"
        
        return "\(activity.activityType.title) · \(when)"
        
    }
    
    // Les 4 repas, toujours affichés, même vides, avec leurs aliments
    var mealCards: [MealCardItem] {
        
        MealType.allCases.map { type in
            
            // Repas sans aliment (ou vidé) : « — »
            let meal = meals.first { $0.mealType == type && !$0.items.isEmpty }
            
            return MealCardItem(mealType: type, kcalText: meal.map { "\(Int($0.total.kcal.rounded()))" }, meal: meal)
            
        }
        
    }
    
    // MARK: - Intentions
    
    //Charger le jour : synthèse, repas et séances ensemble, puis les points de la bande ; garde le contenu affiché pendant un rechargement
    func load() async {
        
        // Après minuit, l'écran passe au nouveau jour s'il suit aujourd'hui
        if followsToday { day = calendar.startOfDay(for: now()) }
        
        if summary == nil || loadState != .loaded { loadState = .loading }
        
        let requested = day
        
        do {
            
            async let summary = profileService.fetchSummary(day: requested)
            async let meals = mealService.fetchDay(requested, mealType: nil, minKcal: nil)
            async let activities = activityService.fetchActivities(day: requested, period: .day, typeID: nil, minDuration: nil, sort: .dateAsc)
            
            let (summaryResponse, mealsResponse, activitiesResponse) = try await (summary, meals, activities)
            
            // Réponse d'un ancien jour (sélections rapides) : ignorée
            guard requested == day, !Task.isCancelled else { return }
            
            self.summary = summaryResponse
            self.meals = mealsResponse.meals
            self.activities = activitiesResponse.activities
            loadState = .loaded
            
        } catch {
            
            // Chargement annulé (onglet quitté, autre jour) : pas d'écran d'erreur
            guard requested == day, !Task.isCancelled else { return }
            
            loadState = .failed((error as? APIError)?.message ?? APIError.invalidResponse.message)
            return
            
        }
        
        await loadMarkedDays(for: requested)
        
    }
    
    //Choisir un jour de la bande (jamais après aujourd'hui)
    func select(day date: Date) async {
        
        let newDay = calendar.startOfDay(for: min(date, now()))
        
        followsToday = calendar.isDate(newDay, inSameDayAs: now())
        
        guard newDay != day else { return }
        
        day = newDay
        await load()
        
    }
    
    //Croix de l'encadré du genre : il ne revient jamais pour ce compte
    func dismissGenderBanner() {
        
        guard let id = profileStore.profile?.id else { return }
        
        dismissedBannerAccounts.insert(id)
        defaults.set(true, forKey: Self.bannerKey(for: id))
            
    }
    
}

extension SummaryViewModel {
    
    // MARK: - Aides
    
    // Clé du choix de la croix, propre au compte
    private static func bannerKey(for id: UUID) -> String {
        
        "genderBannerDismissed.\(id.uuidString)"
        
    }
    
    //Points de la bande : jours notés du mois du jour choisi, et du mois suivant si la semaine le chevauche ; une erreur laisse la bande sans point
    private func loadMarkedDays(for requested: Date) async {
        
        let months = Set(weekDays.map { calendar.dateInterval(of: .month, for: $0.date)?.start ?? $0.date })
        var marked: [String: CalendarDayResponse] = [:]
        
        for month in months {
            
            guard let days = try? await mealService.fetchCalendar(month: month) else { continue }
            
            for day in days { marked[day.date] = day }
            
        }
        
        guard requested == day else { return }
        
        markedDays = marked
        
    }
    
    // Heure d'une séance dans le fuseau de l'iPhone (« 18:30 »)
    private static func timeText(_ date: Date, calendar: Calendar) -> String {
        
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: Locale(identifier: "fr_FR"), calendar: calendar, timeZone: calendar.timeZone))
        
    }
    
    // Jour court d'une séance (« lun. »)
    private static func weekdayText(_ date: Date, calendar: Calendar) -> String {
        
        date.formatted(Date.FormatStyle(locale: Locale(identifier: "fr_FR"), calendar: calendar, timeZone: calendar.timeZone).weekday(.abbreviated))
        
    }
    
}
