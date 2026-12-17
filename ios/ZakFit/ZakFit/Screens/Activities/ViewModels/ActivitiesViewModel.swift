// Activités : séances de la période choisie (semaine en cours par défaut), filtres par type et durée, tri ; carte de la semaine du jour choisi.

import Foundation
import Observation

@MainActor
@Observable
final class ActivitiesViewModel {
    
    // États de l'écran : chargement, erreur (avec « Réessayer »), contenu
    enum LoadState: Equatable {
        
        case loading
        case failed(String)
        case loaded
            
    }
    
    // Puce « ≥ 30 min »
    static let minDuration = 30
    
    // MARK: - État
    private(set) var loadState: LoadState = .loading
    // Jour de référence de la période
    private(set) var day: Date
    private(set) var period: ActivityPeriod = .week
    // Type choisi dans les puces ; nil : tous les types
    private(set) var typeID: UUID?
    private(set) var isLongOnly = false
    private(set) var sort: ActivitySort = .dateDesc
    // Aucune période choisie : l'écran suit la semaine en cours, même après minuit
    private(set) var followsToday = true
    
    // MARK: - Données
    private(set) var response: ActivityHistoryResponse?
    
    private let service: any ActivityServicing
    private let calendar: Calendar
    private let now: () -> Date
    
    init(service: any ActivityServicing, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        
        // Semaines du lundi au dimanche
        var calendar = calendar
        calendar.firstWeekday = 2
        
        self.service = service
        self.calendar = calendar
        self.now = now
        day = calendar.startOfDay(for: now())
        
    }
    
    // MARK: - Sortie pour affichage
    
    var activities: [ActivityResponse] {
        
        response?.activities ?? []
        
    }
    
    var usedTypes: [ActivityTypeResponse] {
        
        response?.usedTypes ?? []
        
    }
    
    // Sous le titre : la période choisie ; rien pour la semaine en cours (affichage par défaut)
    var periodTitle: String? {
        
        isDefault ? nil : PeriodTitle.label(day: day, period: period, calendar: calendar, now: now())
        
    }
    
    // Bouton « Aujourd'hui » à côté de la période, sauf quand elle s'appelle déjà « Aujourd'hui » (jour en cours)
    var showsTodayButton: Bool {
        
        !(period == .day && calendar.isDate(day, inSameDayAs: now()))
        
    }
    
    // Bouton calendrier en orange dès qu'on quitte la semaine en cours (un jour, une autre semaine, un mois), comme l'Historique (F35)
    var isCalendarActive: Bool {
        
        !isDefault
        
    }
    
    // « Cette semaine · 3 séances · 135 min » ; sans la période quand elle est déjà sous le titre
    var countText: String {
        
        let summary = response?.summary ?? .zero
        let count = "\(summary.sessions) \(summary.sessions > 1 ? "séances" : "séance") · \(summary.minutes) min"
        
        return isDefault ? "Cette semaine · \(count)" : count
        
    }
    
    // Titre de la carte : « Activité de la semaine », ou « Semaine du 8 décembre » pour une autre semaine
    var weekTitle: String {
        
        let start = PeriodTitle.weekStart(of: day, calendar: calendar)
        let isCurrentWeek = calendar.dateInterval(of: .weekOfYear, for: day)?.contains(now()) == true
        
        return isCurrentWeek ? "Activité de la semaine" : "Semaine du \(DayTitle.dayMonth(for: start, calendar: calendar, now: now()))"
        
    }
    
    var sessionsText: String {
        
        "\(response?.week.total.sessions ?? 0)"
        
    }
    
    // « séances sur 4 », « séances » sans objectif
    var sessionsCaption: String {
        
        response?.week.goal?.sessions.map { "séances sur \($0)" } ?? "séances"
        
    }
    
    var minutesText: String {
        
        "\(response?.week.total.minutes ?? 0)"
        
    }
    
    // « min effectuées sur 180 », « min effectuées » sans objectif
    var minutesCaption: String {
        
        response?.week.goal?.activeMinutes.map { "min effectuées sur \($0)" } ?? "min effectuées"
        
    }
    
    // Barres du lundi au dimanche ; le jour choisi est mis en avant
    var bars: [WeekBar] {
        
        let start = PeriodTitle.weekStart(of: day, calendar: calendar)
        let minutes = Dictionary((response?.week.days ?? []).map { ($0.date, $0.minutes) }, uniquingKeysWith: { first, _ in first })
        
        return ["L", "M", "M", "J", "V", "S", "D"].enumerated().map { index, letter in
            
            let date = calendar.date(byAdding: .day, value: index, to: start) ?? start
            let value = minutes[MonthGrid.key(for: date, calendar: calendar)] ?? 0
            
            return WeekBar(id: index, letter: letter, minutes: value, isHighlighted: calendar.isDate(date, inSameDayAs: day), accessibilityLabel: "\(DayTitle.text(for: date, calendar: calendar)), \(value) minutes")
            
        }
        
    }
    
    // Aucune séance du tout, ou aucune pour cette période ou ces filtres
    var emptyTitle: String {
        
        usedTypes.isEmpty ? "Aucune activité pour l'instant" : "Aucune séance pour cette période"
        
    }
    
    var emptyMessage: String {
        
        if usedTypes.isEmpty { return "Ajoute ta première séance avec le bouton +." }
        
        return typeID != nil || isLongOnly ? "Choisis « Tous types » ou une autre période." : "Choisis une autre période dans le calendrier."
        
    }
    
    // MARK: - Intentions
    
    //Charger la période avec les filtres et le tri ; garde le contenu affiché pendant un rechargement
    func load() async {
        
        // Après minuit, l'écran passe au nouveau jour s'il suit la semaine en cours
        if followsToday { day = calendar.startOfDay(for: now()) }
        
        // Premier chargement, ou « Réessayer » après une erreur : indicateur de chargement
        if response == nil || loadState != .loaded { loadState = .loading }
        
        let requested = Request(day: day, period: period, typeID: typeID, isLongOnly: isLongOnly, sort: sort)
        
        do {
            
            let response = try await service.fetchActivities(day: requested.day, period: requested.period, typeID: requested.typeID, minDuration: requested.isLongOnly ? Self.minDuration : nil, sort: requested.sort)
            
            // Réponse d'une ancienne demande (sélections rapides) : ignorée
            guard requested == currentRequest, !Task.isCancelled else { return }
            
            self.response = response
            loadState = .loaded
            
        } catch {
            
            // Chargement annulé (onglet quitté, nouvelle sélection) : pas d'écran d'erreur
            guard requested == currentRequest, !Task.isCancelled else { return }
            
            loadState = .failed((error as? APIError)?.message ?? APIError.invalidResponse.message)
            
        }
        
    }
    
    //Choisir un type dans les puces (nil : « Tous types »)
    func select(type: UUID?) async {
        
        guard type != typeID else { return }
        
        typeID = type
        await load()
        
    }
    
    //Puce « ≥ 30 min » : la toucher l'active ou la retire
    func toggleLongOnly() async {
        
        isLongOnly.toggle()
        await load()
        
    }
    
    func select(sort: ActivitySort) async {
        
        guard sort != self.sort else { return }
        
        self.sort = sort
        await load()
        
    }
    
    //Période choisie dans la modale : jour de référence (jamais après aujourd'hui) et jour, semaine ou mois
    func select(day date: Date, period: ActivityPeriod) async {
        
        let newDay = calendar.startOfDay(for: min(date, now()))
        
        followsToday = calendar.isDate(newDay, inSameDayAs: now()) && period == .week
        
        guard newDay != day || period != self.period else { return }
        
        day = newDay
        self.period = period
        response = nil
        await load()
        
    }
    
    //Revenir à la semaine en cours
    func goToToday() async {
        
        await select(day: now(), period: .week)
        
    }
    
    // Semaine en cours, suivie après minuit
    private var isDefault: Bool {
        
        followsToday && period == .week
        
    }
    
    private var currentRequest: Request {
        
        Request(day: day, period: period, typeID: typeID, isLongOnly: isLongOnly, sort: sort)
        
    }
    
    // Demande envoyée à l'API, pour reconnaître une réponse dépassée
    private struct Request: Equatable {
        
        let day: Date
        let period: ActivityPeriod
        let typeID: UUID?
        let isLongOnly: Bool
        let sort: ActivitySort
        
    }
    
}
