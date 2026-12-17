// Historique : période choisie dans le calendrier (semaine en cours par défaut ; jour, semaine ou mois autour d'un jour), totaux de chaque jour pour les 5 graphiques, jour touché sur un graphique.
// Jour seul : calories par type de repas, minutes et calories brûlées heure par heure (repas et séances du jour, rangés dans l'app).

import Foundation
import Observation

@MainActor
@Observable
final class HistoryViewModel {
    
    // États de l'écran : chargement, erreur (avec « Réessayer »), contenu
    enum LoadState: Equatable {
        
        case loading
        case failed(String)
        case loaded
            
    }
    
    // MARK: - État
    private(set) var loadState: LoadState = .loading
    // Jour de référence et période autour de lui (comme l'écran Activités)
    private(set) var day: Date
    private(set) var period: ActivityPeriod = .week
    // Aucune période choisie : l'écran suit la semaine en cours, même après minuit
    private(set) var followsToday = true
    // Jour touché sur un graphique (rang dans la période) ; nil : toute la période
    private(set) var selectedIndex: Int?
    // Jour seul : type de repas touché (rang dans MealType.allCases) et heure touchée (0 à 23)
    private(set) var selectedMeal: Int?
    private(set) var selectedHour: Int?
    
    // MARK: - Données
    private(set) var days: [HistoryResponse.Day] = []
    // Jour seul : repas du jour (avec leur type) et séances du jour (avec leur heure)
    private(set) var meals: [MealResponse] = []
    private(set) var activities: [ActivityResponse] = []
    
    private let profileService: any ProfileServicing
    private let mealService: any MealServicing
    private let activityService: any ActivityServicing
    private let calendar: Calendar
    private let now: () -> Date
    
    init(profileService: any ProfileServicing, mealService: any MealServicing, activityService: any ActivityServicing, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        
        // Semaines du lundi au dimanche
        var calendar = calendar
        calendar.firstWeekday = 2
        
        self.profileService = profileService
        self.mealService = mealService
        self.activityService = activityService
        self.calendar = calendar
        self.now = now
        day = calendar.startOfDay(for: now())
        
    }
    
    // MARK: - Sortie pour affichage
    
    // Premier et dernier jour de la période
    var start: Date {
        
        calendar.dateInterval(of: period.component, for: day)?.start ?? day
        
    }
    
    var end: Date {
        
        guard let interval = calendar.dateInterval(of: period.component, for: day) else { return day }
        
        return calendar.date(byAdding: .day, value: -1, to: interval.end) ?? day
        
    }
    
    // « Cette semaine », « Semaine du 9 novembre », « Lundi 10 novembre », « Ce mois-ci »… sous le titre
    var periodTitle: String {
        
        PeriodTitle.label(day: day, period: period, calendar: calendar, now: now())
        
    }
    
    // « Cette semaine » à côté de la période : retour à la semaine en cours
    var showsCurrentWeekButton: Bool {
        
        !followsToday
        
    }
    
    // Bouton calendrier en orange : une période ou un jour choisi
    var isCalendarActive: Bool {
        
        !followsToday || selectedDay != nil
        
    }
    
    // Période sans repas ni séance : un message à la place des graphiques
    var isEmpty: Bool {
        
        days.allSatisfy { $0.meals == 0 && $0.sessions == 0 }
        
    }
    
    // Jour proposé à l'ouverture du calendrier : le jour touché, sinon le jour de référence
    var pickerDay: Date {
        
        selectedDay.map { date(of: $0.id) } ?? day
        
    }
    
    // Jours des graphiques : repère de l'axe, kcal, minutes, cumul brûlé et objectifs du jour ; rien après aujourd'hui
    var chartDays: [HistoryChartPoint] {
        
        var burned = 0
        
        return days.indices.map { index in
            
            let date = date(of: index)
            let goal = days[index].goal
            burned += days[index].burnedKcal
            
            return HistoryChartPoint(
                id: index,
                label: axisLabel(index: index, date: date),
                isFuture: date > today,
                kcal: days[index].consumed.kcal,
                minutes: days[index].minutes,
                burnedTotal: burned,
                calorieGoal: goal?.dailyCalories,
                minutesGoal: goal?.weeklyActiveMinutes.map(Self.dailyMinutes),
                accessibilityLabel: DayTitle.text(for: date, calendar: calendar)
            )
            
        }
        
    }
    
    // Objectif calorique de chaque jour, en escalier
    var calorieGoal: [GoalStep] {
        
        GoalStep.steps(from: days.map { $0.goal?.dailyCalories })
        
    }
    
    // Objectif de minutes par jour : celui de la semaine ÷ 7, arrondi (180 min → 26)
    var minutesGoal: [GoalStep] {
        
        GoalStep.steps(from: days.map { $0.goal?.weeklyActiveMinutes.map(Self.dailyMinutes) })
        
    }
    
    // Objectif du cumul brûlé : celui de la semaine au prorata des jours de la période (1500 kcal par semaine → 6429 sur 30 jours)
    var burnedGoal: GoalStep? {
        
        let shares = days.compactMap { $0.goal?.weeklyBurnedCalories }.map { Double($0) / 7 }
        
        guard !shares.isEmpty else { return nil }
        
        return GoalStep(start: 0, end: days.count - 1, value: Int(shares.reduce(0, +).rounded()))
        
    }
    
    // Jour touché, s'il fait partie des jours affichés
    var selectedDay: HistoryChartPoint? {
        
        guard let selectedIndex, days.indices.contains(selectedIndex) else { return nil }
        
        return chartDays[selectedIndex]
        
    }
    
    // Bulles du jour touché : sa valeur seule
    var calorieTooltip: String? {
        
        selectedDay.map { "\(Int($0.kcal.rounded())) kcal" }
        
    }
    
    var minutesTooltip: String? {
        
        selectedDay.map { "\($0.minutes) min" }
        
    }
    
    var burnedTooltip: String? {
        
        selectedDay.map { "\($0.burnedTotal) kcal" }
        
    }
    
    // VoiceOver, valeur de chaque graphique : le jour touché, sa valeur et son objectif
    var calorieAccessibilityValue: String {
        
        selectedDay.map { "\($0.accessibilityLabel), \(Int($0.kcal.rounded())) kcal\($0.calorieGoal.map { ", objectif \($0)" } ?? "")" } ?? Self.noDayText
        
    }
    
    var minutesAccessibilityValue: String {
        
        selectedDay.map { "\($0.accessibilityLabel), \($0.minutes) minutes\($0.minutesGoal.map { ", objectif \($0)" } ?? "")" } ?? Self.noDayText
        
    }
    
    var burnedAccessibilityValue: String {
        
        selectedDay.map { "\($0.accessibilityLabel), \($0.burnedTotal) kcal depuis le début de la période\(burnedGoal.map { ", objectif \($0.value)" } ?? "")" } ?? Self.noDayText
        
    }
    
    // VoiceOver, quand un jour est touché : « Jeudi 11 décembre, 1060 kcal, 45 min »
    var selectedAnnouncement: String? {
        
        selectedDay.map { "\($0.accessibilityLabel), \(Int($0.kcal.rounded())) kcal, \($0.minutes) min" }
        
    }
    
    // « Macros · moyenne par jour », « Macros · jeudi 11 » pour le jour touché
    var macrosTitle: String {
        
        if isSingleDay { return "Macros du jour" }
        
        return selectedTitle.map { "Macros · \($0)" } ?? "Macros · moyenne par jour"
        
    }
    
    var sessionsTitle: String {
        
        if isSingleDay { return "Séances par type" }
        
        return selectedTitle.map { "Séances · \($0)" } ?? "Séances par type"
        
    }
    
    var noSessionText: String {
        
        selectedDay == nil && !isSingleDay ? "Aucune séance sur cette période." : "Aucune séance ce jour-là."
        
    }
    
    // Macros du jour touché, ou moyenne des jours où au moins un repas est noté, face à la moyenne de leurs objectifs
    var macros: [DayMacro] {
        
        let counted = selectedDay.map { [days[$0.id]] } ?? days.filter { $0.meals > 0 }
        let goals = (counted.isEmpty ? days : counted).compactMap(\.goal)
        
        func average(_ grams: (Nutrients) -> Double) -> Double {
            
            counted.isEmpty ? 0 : counted.map { grams($0.consumed) }.reduce(0, +) / Double(counted.count)
            
        }
        
        func goal(_ value: (SummaryResponse.Goal) -> Int?) -> Int? {
            
            let values = goals.compactMap(value)
            
            return values.isEmpty ? nil : Int((Double(values.reduce(0, +)) / Double(values.count)).rounded())
            
        }
        
        return [
            DayMacro(title: "Protéines", grams: average(\.protein), goal: goal(\.proteinG)),
            DayMacro(title: "Glucides", grams: average(\.carbs), goal: goal(\.carbsG)),
            DayMacro(title: "Lipides", grams: average(\.fat), goal: goal(\.fatG))
        ]
        
    }
    
    // Types de sport du jour touché ou de la période, du plus long au plus court ; au-delà de 4, les 3 plus longs et « Autres »
    var typeSlices: [TypeSlice] {
        
        let source = selectedDay.map { [days[$0.id]] } ?? days
        var totals: [String: (minutes: Int, sessions: Int)] = [:]
        
        for type in source.flatMap(\.types) {
            
            totals[type.name, default: (0, 0)].minutes += type.minutes
            totals[type.name, default: (0, 0)].sessions += type.sessions
            
        }
        
        let slices = totals
            .map { TypeSlice(name: $0.key, title: ActivityTypeName.title(for: $0.key), minutes: $0.value.minutes, sessions: $0.value.sessions) }
            .sorted { ($0.minutes, $1.title) > ($1.minutes, $0.title) }
            
        guard slices.count > Self.maxSlices else { return slices }
        
        let others = slices.dropFirst(Self.maxSlices - 1)
        
        return Array(slices.prefix(Self.maxSlices - 1)) + [TypeSlice(name: "others", title: "Autres", minutes: others.reduce(0) { $0 + $1.minutes }, sessions: others.reduce(0) { $0 + $1.sessions })]
        
    }
    
    // Centre de l'anneau : « 135 min », « 3 séances »
    var typesMinutesText: String {
        
        "\(typeSlices.reduce(0) { $0 + $1.minutes }) min"
        
    }
    
    var typesSessionsText: String {
        
        let sessions = typeSlices.reduce(0) { $0 + $1.sessions }
        
        return "\(sessions) \(sessions > 1 ? "séances" : "séance")"
        
    }
    
    // Jour seul
    
    // Période d'un jour : repas par type et activité heure par heure à la place des courbes par jour
    var isSingleDay: Bool {
        
        period == .day
        
    }
    
    // Calories de chaque type de repas, dans l'ordre de la journée (icône sous la barre)
    var mealPoints: [HistoryChartPoint] {
        
        MealType.allCases.enumerated().map { index, type in
            
            let kcal = meals.filter { $0.mealType == type }.map(\.total.kcal).reduce(0, +)
            
            return HistoryChartPoint(id: index, label: type.title, isFuture: false, kcal: kcal, minutes: 0, burnedTotal: 0, calorieGoal: nil, minutesGoal: nil, accessibilityLabel: type.name, icon: type.icon)
            
        }
        
    }
    
    // Valeur grisée au-dessus d'une barre de repas : « 680 kcal » ; rien pour un repas vide
    func mealValue(_ point: HistoryChartPoint) -> String? {
        
        point.kcal > 0 ? "\(Int(point.kcal.rounded())) kcal" : nil
        
    }
    
    // À droite de la légende : « Total 1640 / 2000 kcal » (sans objectif : « Total 1640 kcal »)
    var mealTotalText: String {
        
        let total = Int(mealPoints.map(\.kcal).reduce(0, +).rounded())
        
        return "Total \(total)\(days.first?.goal.map { " / \($0.dailyCalories)" } ?? "") kcal"
        
    }
    
    // VoiceOver : le repas touché, sinon chaque repas noté
    var mealAccessibilityValue: String {
        
        if let selectedMeal, mealPoints.indices.contains(selectedMeal) {
            
            let point = mealPoints[selectedMeal]
            
            return "\(point.accessibilityLabel), \(Int(point.kcal.rounded())) kcal"
            
        }
        
        let noted = mealPoints.filter { $0.kcal > 0 }.map { "\($0.accessibilityLabel), \(Int($0.kcal.rounded())) kcal" }
        
        return noted.isEmpty ? "Aucun repas noté" : noted.joined(separator: " ; ")
        
    }
    
    // Les 24 heures du jour : minutes d'activité et kcal brûlées en cumul depuis minuit ; rien après l'heure actuelle
    var hourPoints: [HistoryChartPoint] {
        
        var minutes = Array(repeating: 0.0, count: Self.hours)
        var burned = Array(repeating: 0.0, count: Self.hours)
        
        // Une séance se répartit sur les heures qu'elle couvre (18 h 30 pendant 45 min : 30 min à 18 h, 15 min à 19 h) ; ses kcal au prorata ; après minuit, le reste compte à 23 h
        // Seulement les séances de ce jour ; minute de départ lue à l'heure de l'iPhone (un jour de changement d'heure garde ses 24 heures)
        for activity in activities where calendar.isDate(activity.performedAt, inSameDayAs: day) {
            
            let time = calendar.dateComponents([.hour, .minute], from: activity.performedAt)
            let startMinute = (time.hour ?? 0) * 60 + (time.minute ?? 0)
            var remaining = activity.durationMin
            var minute = startMinute
            
            while remaining > 0 {
                
                let hour = min(minute / 60, Self.hours - 1)
                let share = hour == Self.hours - 1 ? remaining : min(remaining, 60 - minute % 60)
                
                minutes[hour] += Double(share)
                burned[hour] += Double(activity.burnedCalories ?? 0) * Double(share) / Double(activity.durationMin)
                remaining -= share
                minute += share
                
            }
            
        }
        
        let isToday = calendar.isDate(day, inSameDayAs: today)
        let currentHour = calendar.component(.hour, from: now())
        var total = 0.0
        
        return (0..<Self.hours).map { hour in
            
            total += burned[hour]
            
            return HistoryChartPoint(
                id: hour,
                label: hour % Self.hourStep == 0 ? "\(hour) h" : "",
                isFuture: isToday && hour > currentHour,
                kcal: 0,
                minutes: Int(minutes[hour].rounded()),
                burnedTotal: Int(total.rounded()),
                calorieGoal: nil,
                minutesGoal: nil,
                accessibilityLabel: "\(hour) h"
            )
            
        }
        
    }
    
    // Échelle des minutes par heure : 0, 15, 30, 45, 60
    var hourScale: [Int] {
        
        Array(stride(from: 0, through: 60, by: 15))
        
    }
    
    // Objectif du cumul brûlé sur un jour : celui de la semaine ÷ 7 (1500 kcal → 214)
    var dayBurnedGoal: GoalStep? {
        
        days.first?.goal?.weeklyBurnedCalories.map { GoalStep(start: 0, end: Self.hours - 1, value: Int((Double($0) / 7).rounded())) }
        
    }
    
    // Heure touchée, si elle est passée
    var selectedHourPoint: HistoryChartPoint? {
        
        guard let selectedHour, hourPoints.indices.contains(selectedHour) else { return nil }
        
        return hourPoints[selectedHour]
        
    }
    
    // Bulles de l'heure touchée
    var hourMinutesTooltip: String? {
        
        selectedHourPoint.map { "\($0.minutes) min" }
        
    }
    
    var hourBurnedTooltip: String? {
        
        selectedHourPoint.map { "\($0.burnedTotal) kcal" }
        
    }
    
    // VoiceOver : l'heure touchée et sa valeur
    var hourMinutesAccessibilityValue: String {
        
        selectedHourPoint.map { "\($0.accessibilityLabel), \($0.minutes) minutes" } ?? Self.noHourText
        
    }
    
    var hourBurnedAccessibilityValue: String {
        
        selectedHourPoint.map { "\($0.accessibilityLabel), \($0.burnedTotal) kcal depuis minuit\(dayBurnedGoal.map { ", objectif \($0.value)" } ?? "")" } ?? Self.noHourText
        
    }
    
    // VoiceOver, quand un repas est touché : « Déjeuner, 680 kcal »
    var mealAnnouncement: String? {
        
        guard let selectedMeal, mealPoints.indices.contains(selectedMeal) else { return nil }
        
        return mealAccessibilityValue
        
    }
    
    // VoiceOver, quand une heure est touchée : « 18 h, 30 min »
    var hourAnnouncement: String? {
        
        selectedHourPoint.map { "\($0.accessibilityLabel), \($0.minutes) min" }
        
    }
    
    // Légende de l'objectif, avec son unité
    var kcalGoalLegend: String {
        
        "objectif (kcal)"
        
    }
    
    var minutesGoalLegend: String {
        
        "objectif (min)"
        
    }
    
    // VoiceOver, jour seul : balayer passe au repas ou à l'heure suivante
    var mealHint: String {
        
        "Balaie vers le haut ou le bas pour choisir un repas"
        
    }
    
    var hourHint: String {
        
        "Balaie vers le haut ou le bas pour choisir une heure"
        
    }
    
    // MARK: - Intentions
    
    //Charger la période ; garde le contenu affiché pendant un rechargement ; la réponse d'une période quittée est ignorée
    func load() async {
        
        // Après minuit, la semaine en cours suit le nouveau jour
        if followsToday, !calendar.isDate(day, inSameDayAs: today) {
            
            day = today
            clear()
            
        }
        
        if days.isEmpty || loadState != .loaded { loadState = .loading }
        
        let requested = (start, end)
        // Jour seul : en plus des totaux, les repas et les séances du jour, lus ensemble
        let isDay = isSingleDay
        
        do {
            
            async let history = profileService.fetchHistory(from: requested.0, to: requested.1)
            async let dayMeals = isDay ? mealService.fetchDay(requested.0, mealType: nil, minKcal: nil).meals : []
            async let dayActivities = isDay ? activityService.fetchActivities(day: requested.0, period: .day, typeID: nil, minDuration: nil, sort: .dateAsc).activities : []
            let response = try await history
            let loadedMeals = try await dayMeals
            let loadedActivities = try await dayActivities
            
            guard requested == (start, end), !Task.isCancelled else { return }
            
            days = response.days
            meals = loadedMeals
            activities = loadedActivities
            
            // Un jour touché qui ne fait plus partie des jours reçus est oublié
            if let selectedIndex, !days.indices.contains(selectedIndex) { self.selectedIndex = nil }
            
            loadState = .loaded
            
        } catch {
            
            // Chargement annulé (onglet quitté, autre période) : pas d'écran d'erreur
            guard requested == (start, end), !Task.isCancelled else { return }
            
            loadState = .failed((error as? APIError)?.message ?? APIError.invalidResponse.message)
            
        }
        
    }
    
    //Période choisie dans le calendrier : jour, semaine ou mois autour d'un jour (jamais après aujourd'hui) ; la semaine d'aujourd'hui redevient la période par défaut
    func select(day date: Date, period: ActivityPeriod) async {
        
        let newDay = calendar.startOfDay(for: min(date, now()))
        let isCurrentWeek = period == .week && calendar.isDate(newDay, equalTo: today, toGranularity: .weekOfYear)
        let target = isCurrentWeek ? today : newDay
        
        followsToday = isCurrentWeek
        selectedIndex = nil
        selectedMeal = nil
        selectedHour = nil
        
        guard target != day || period != self.period else { return }
        
        day = target
        self.period = period
        clear()
        await load()
        
    }
    
    //« Cette semaine » : retour à la semaine en cours
    func goToCurrentWeek() async {
        
        await select(day: now(), period: .week)
        
    }
    
    //Toucher un jour sur un graphique : il est mis en avant partout ; retoucher le même jour revient à la période ; jamais un jour à venir, ni pendant un chargement
    func touch(index: Int) {
        
        guard loadState == .loaded, days.indices.contains(index), !chartDays[index].isFuture else { return }
        
        selectedIndex = selectedIndex == index ? nil : index
        
    }
    
    //Jour seul, toucher un type de repas : mis en avant ; retoucher revient au jour
    func touchMeal(index: Int) {
        
        guard loadState == .loaded, mealPoints.indices.contains(index) else { return }
        
        selectedMeal = selectedMeal == index ? nil : index
        
    }
    
    //Jour seul, toucher une heure : mise en avant sur les minutes et le cumul ; retoucher revient au jour ; jamais une heure à venir
    func touchHour(index: Int) {
        
        guard loadState == .loaded, hourPoints.indices.contains(index), !hourPoints[index].isFuture else { return }
        
        selectedHour = selectedHour == index ? nil : index
        
    }
    
    //VoiceOver, jour seul : repas ou heure suivante ou précédente
    func touchAdjacentMeal(forward: Bool) {
        
        let target = selectedMeal.map { forward ? min($0 + 1, mealPoints.count - 1) : max($0 - 1, 0) } ?? (forward ? 0 : mealPoints.count - 1)
        
        if target != selectedMeal { touchMeal(index: target) }
        
    }
    
    func touchAdjacentHour(forward: Bool) {
        
        let past = hourPoints.filter { !$0.isFuture }.map(\.id)
        
        guard let first = past.first, let last = past.last else { return }
        
        let target = selectedHour.map { forward ? min($0 + 1, last) : max($0 - 1, first) } ?? (forward ? first : last)
        
        if target != selectedHour { touchHour(index: target) }
        
    }
    
    //VoiceOver : jour suivant ou précédent parmi les jours passés (depuis la période : le premier ou le dernier)
    func touchAdjacent(forward: Bool) {
        
        let past = chartDays.filter { !$0.isFuture }.map(\.id)
        
        guard let first = past.first, let last = past.last else { return }
        
        let target = selectedIndex.map { forward ? min($0 + 1, last) : max($0 - 1, first) } ?? (forward ? first : last)
        
        if target != selectedIndex { touch(index: target) }
        
    }
    
}

extension HistoryViewModel {
    
    // MARK: - Aides
    
    private static let letters = ["L", "M", "M", "J", "V", "S", "D"]
    
    private static let maxSlices = 4
    
    private static let noDayText = "Aucun jour choisi"
    
    private static let noHourText = "Aucune heure choisie"
    
    // Jour seul : 24 heures, un repère toutes les 6 heures (0 h, 6 h, 12 h, 18 h)
    private static let hours = 24
    
    private static let hourStep = 6
    
    //Objectif de minutes par jour : celui de la semaine ÷ 7, arrondi
    private static func dailyMinutes(_ weekly: Int) -> Int {
        
        Int((Double(weekly) / 7).rounded())
        
    }
    
    private var today: Date {
        
        calendar.startOfDay(for: now())
        
    }
    
    // « jeudi 11 » : jour touché, dans les titres des macros et des séances
    private var selectedTitle: String? {
        
        selectedDay.map { day in
            
            let date = date(of: day.id)
            let weekday = date.formatted(Date.FormatStyle(locale: Locale(identifier: "fr_FR"), calendar: calendar, timeZone: calendar.timeZone).weekday(.wide))
            
            return "\(weekday) \(calendar.component(.day, from: date))"
            
        }
        
    }
    
    private func date(of index: Int) -> Date {
        
        calendar.date(byAdding: .day, value: index, to: start) ?? start
        
    }
    
    // Semaine (7 jours au plus) : initiale du jour ; au-delà : numéro du jour tous les 7 jours (1, 8, 15, 22, 29 sur un mois) et celui du jour touché
    private func axisLabel(index: Int, date: Date) -> String {
        
        guard days.count > 7 else { return Self.letters[(calendar.component(.weekday, from: date) + 5) % 7] }
        
        return index % 7 == 0 || index == selectedIndex ? "\(calendar.component(.day, from: date))" : ""
        
    }
    
    //Nouvelle période : plus de jour, de repas ni d'heure touchés, ni d'anciens chiffres (sous les dates de la nouvelle période)
    private func clear() {
        
        selectedIndex = nil
        selectedMeal = nil
        selectedHour = nil
        days = []
        meals = []
        activities = []
        loadState = .loading
        
    }
    
}
