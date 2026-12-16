// Historique : période (semaine ou mois en cours, plage choisie dans le calendrier), totaux de chaque jour pour les 5 graphiques, jour touché sur un graphique.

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
    
    // Période affichée : semaine ou mois en cours, ou plage choisie dans le calendrier (premier et dernier jour)
    enum Period: Equatable {
        
        case current(HistoryRange)
        case range(start: Date, end: Date)
            
    }
    
    // MARK: - État
    private(set) var loadState: LoadState = .loading
    private(set) var period: Period = .current(.week)
    // Jour touché sur un graphique (rang dans la période) ; nil : toute la période
    private(set) var selectedIndex: Int?
    
    // MARK: - Données
    private(set) var days: [HistoryResponse.Day] = []
    // Premier et dernier jour de la période
    private(set) var start: Date
    private(set) var end: Date
    
    private let profileService: any ProfileServicing
    private let calendar: Calendar
    private let now: () -> Date
    
    init(profileService: any ProfileServicing, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        
        // Semaines du lundi au dimanche
        var calendar = calendar
        calendar.firstWeekday = 2
        
        self.profileService = profileService
        self.calendar = calendar
        self.now = now
        (start, end) = Self.bounds(of: .current(.week), calendar: calendar, now: now())
        
    }
    
    // MARK: - Sortie pour affichage
    
    // Segment choisi ; aucun quand une plage ou un jour est choisi (le bouton calendrier passe alors en orange)
    var segment: HistoryRange? {
        
        guard selectedIndex == nil, case .current(let range) = period else { return nil }
        
        return range
        
    }
    
    var isCalendarActive: Bool {
        
        segment == nil
        
    }
    
    // Période sans repas ni séance : un message à la place des graphiques
    var isEmpty: Bool {
        
        days.allSatisfy { $0.meals == 0 && $0.sessions == 0 }
        
    }
    
    // Jour et période proposés à l'ouverture du calendrier
    var pickerPeriod: ActivityPeriod {
        
        switch period {
            
        case .current(.week) : .week
        case .current(.month) : .month
        case .range(let start, let end) : start == end ? .day : (calendar.isDate(start, equalTo: end, toGranularity: .weekOfYear) ? .week : .month)
            
        }
        
    }
    
    var pickerDay: Date {
        
        selectedIndex.map(date(of:)) ?? min(end, today)
        
    }
    
    // Jours des graphiques : repère de l'axe, kcal, minutes et cumul brûlé ; rien après aujourd'hui
    var chartDays: [HistoryChartDay] {
        
        var burned = 0
        
        return days.indices.map { index in
            
            let date = date(of: index)
            burned += days[index].burnedKcal
            
            return HistoryChartDay(id: index, label: axisLabel(index: index, date: date), isFuture: date > today, kcal: days[index].consumed.kcal, minutes: days[index].minutes, burnedTotal: burned, accessibilityLabel: DayTitle.text(for: date, calendar: calendar))
            
        }
        
    }
    
    // Objectif calorique de chaque jour, en escalier
    var calorieGoal: [GoalStep] {
        
        GoalStep.steps(from: days.map { $0.goal?.dailyCalories })
        
    }
    
    // Objectif de minutes par jour : celui de la semaine ÷ 7, arrondi (180 min → 26)
    var minutesGoal: [GoalStep] {
        
        GoalStep.steps(from: days.map { day in day.goal?.weeklyActiveMinutes.map { Int((Double($0) / 7).rounded()) } })
        
    }
    
    // Objectif du cumul brûlé : celui de la semaine au prorata des jours de la période (1500 kcal par semaine → 6429 sur 30 jours)
    var burnedGoal: GoalStep? {
        
        let shares = days.compactMap { $0.goal?.weeklyBurnedCalories }.map { Double($0) / 7 }
        
        guard !shares.isEmpty else { return nil }
        
        return GoalStep(start: 0, end: days.count - 1, value: Int(shares.reduce(0, +).rounded()))
        
    }
    
    var selectedDay: HistoryChartDay? {
        
        guard let selectedIndex, chartDays.indices.contains(selectedIndex) else { return nil }
        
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
    
    // « Macros · moyenne par jour », « Macros · jeudi 11 » pour le jour touché
    var macrosTitle: String {
        
        selectedTitle.map { "Macros · \($0)" } ?? "Macros · moyenne par jour"
        
    }
    
    var sessionsTitle: String {
        
        selectedTitle.map { "Séances · \($0)" } ?? "Séances par type"
        
    }
    
    // Macros du jour touché, ou moyenne des jours où au moins un repas est noté, face à la moyenne de leurs objectifs
    var macros: [DayMacro] {
        
        let counted = selectedIndex.map { [days[$0]] } ?? days.filter { $0.meals > 0 }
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
    
    // Types de sport du jour touché ou de la période, du plus long au plus court
    var typeSlices: [TypeSlice] {
        
        let source = selectedIndex.map { [days[$0]] } ?? days
        var totals: [String: (minutes: Int, sessions: Int)] = [:]
        
        for type in source.flatMap(\.types) {
            
            totals[type.name, default: (0, 0)].minutes += type.minutes
            totals[type.name, default: (0, 0)].sessions += type.sessions
            
        }
        
        let slices = totals
            .map { TypeSlice(name: $0.key, title: ActivityTypeName.title(for: $0.key), minutes: $0.value.minutes, sessions: $0.value.sessions) }
            .sorted { ($0.minutes, $1.title) > ($1.minutes, $0.title) }
            
        // Plus de 4 types : les 3 plus longs, puis « Autres » (l'anneau et sa légende restent lisibles)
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
    
    // MARK: - Intentions
    
    //Charger la période ; garde le contenu affiché pendant un rechargement ; la réponse d'une période quittée est ignorée
    func load() async {
        
        if days.isEmpty || loadState != .loaded { loadState = .loading }
        
        let requested = (start, end)
        
        do {
            
            let response = try await profileService.fetchHistory(from: requested.0, to: requested.1)
            
            guard requested == (start, end), !Task.isCancelled else { return }
            
            days = response.days
            loadState = .loaded
            
        } catch {
            
            // Chargement annulé (onglet quitté, autre période) : pas d'écran d'erreur
            guard requested == (start, end), !Task.isCancelled else { return }
            
            loadState = .failed((error as? APIError)?.message ?? APIError.invalidResponse.message)
            
        }
        
    }
    
    //Semaine ou mois en cours ; retoucher le segment après un jour touché revient à la période
    func select(range: HistoryRange) async {
        
        selectedIndex = nil
        
        guard period != .current(range) else { return }
        
        await show(.current(range))
        
    }
    
    //Période choisie dans le calendrier (jour, semaine ou mois autour d'un jour) ; la semaine ou le mois en cours reprend son segment
    func select(day: Date, period pickerPeriod: ActivityPeriod) async {
        
        guard let interval = calendar.dateInterval(of: pickerPeriod.component, for: day),
              let last = calendar.date(byAdding: .day, value: -1, to: interval.end) else { return }
              
        selectedIndex = nil
        
        let isCurrent = interval.contains(today)
        
        switch pickerPeriod {
            
        case .week where isCurrent : await show(.current(.week))
        case .month where isCurrent : await show(.current(.month))
        default : await show(.range(start: interval.start, end: last))
            
        }
        
    }
    
    //Toucher un jour sur un graphique : il est mis en avant partout ; retoucher le même jour revient à la période ; jamais un jour à venir
    func touch(index: Int) {
        
        guard chartDays.indices.contains(index), !chartDays[index].isFuture else { return }
        
        selectedIndex = selectedIndex == index ? nil : index
        
    }
    
}

extension HistoryViewModel {
    
    // MARK: - Aides
    
    private var today: Date {
        
        calendar.startOfDay(for: now())
        
    }
    
    // « jeudi 11 » : jour touché, dans les titres des macros et des séances
    private var selectedTitle: String? {
        
        selectedIndex.map { index in
            
            let date = date(of: index)
            let weekday = date.formatted(Date.FormatStyle(locale: Locale(identifier: "fr_FR"), calendar: calendar, timeZone: calendar.timeZone).weekday(.wide))
            
            return "\(weekday) \(calendar.component(.day, from: date))"
            
        }
        
    }
    
    private func date(of index: Int) -> Date {
        
        calendar.date(byAdding: .day, value: index, to: start) ?? start
        
    }
    
    // Semaine (7 jours au plus) : initiale du jour ; au-delà : numéro du jour tous les 7 jours (1, 8, 15, 22, 29 sur un mois)
    private func axisLabel(index: Int, date: Date) -> String {
        
        guard days.count > 7 else { return Self.letters[(calendar.component(.weekday, from: date) + 5) % 7] }
        
        return index % 7 == 0 ? "\(calendar.component(.day, from: date))" : ""
        
    }
    
    private static let letters = ["L", "M", "M", "J", "V", "S", "D"]
    
    private static let maxSlices = 4
    
    //Changer de période et la charger
    private func show(_ newPeriod: Period) async {
        
        period = newPeriod
        (start, end) = Self.bounds(of: newPeriod, calendar: calendar, now: now())
        await load()
        
    }
    
    //Premier et dernier jour d'une période
    private static func bounds(of period: Period, calendar: Calendar, now: Date) -> (Date, Date) {
        
        switch period {
            
        case .range(let start, let end) :
            return (start, end)
            
        case .current(let range) :
            guard let interval = calendar.dateInterval(of: range.component, for: now),
                  let last = calendar.date(byAdding: .day, value: -1, to: interval.end) else {
                
                let today = calendar.startOfDay(for: now)
                return (today, today)
                
            }
            
            return (interval.start, last)
            
        }
        
    }
    
}
