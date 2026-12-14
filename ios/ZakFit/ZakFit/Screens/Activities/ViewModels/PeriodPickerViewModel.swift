// Choisir une période (modale de l'écran Activités) : même calendrier que Repas (points repas et activité), jour de référence, jour, semaine ou mois, aperçu de la période.

import Foundation
import Observation

@MainActor
@Observable
final class PeriodPickerViewModel {
    
    // MARK: - État
    private(set) var isLoadingPreview = false
    private(set) var previewError: String?
    
    // MARK: - Données
    // Premier jour du mois affiché
    private(set) var month: Date
    private(set) var selectedDay: Date
    private(set) var period: ActivityPeriod
    private(set) var markedDays: [String: CalendarDayResponse] = [:]
    private(set) var preview: ActivityHistoryResponse?
    
    private let activityService: any ActivityServicing
    private let mealService: any MealServicing
    private let calendar: Calendar
    private let now: () -> Date
    
    init(activityService: any ActivityServicing, mealService: any MealServicing, day: Date, period: ActivityPeriod, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        
        // Semaines du lundi au dimanche
        var calendar = calendar
        calendar.firstWeekday = 2
        
        self.activityService = activityService
        self.mealService = mealService
        self.calendar = calendar
        self.now = now
        self.period = period
        selectedDay = calendar.startOfDay(for: day)
        month = calendar.dateInterval(of: .month, for: day)?.start ?? day
        
    }
    
    // MARK: - Sortie pour affichage
    
    var monthTitle: String {
        
        DayTitle.month(for: month, calendar: calendar, now: now())
        
    }
    
    // Jamais après le mois en cours
    var canGoNext: Bool {
        
        guard let current = calendar.dateInterval(of: .month, for: now())?.start else { return false }
        
        return month < current
        
    }
    
    // Semaines du mois, la période choisie surlignée
    var weeks: [[CalendarDay?]] {
        
        MonthGrid.weeks(month: month, selectedDay: selectedDay, today: today, markedDays: markedDays, period: calendar.dateInterval(of: period.component, for: selectedDay), calendar: calendar)
        
    }
    
    // Jour de l'iPhone (bouton « Aujourd'hui »)
    var today: Date {
        
        calendar.startOfDay(for: now())
        
    }
    
    // Libellé de l'aperçu : « Semaine du 8 au 14 décembre »
    var previewTitle: String {
        
        PeriodTitle.range(day: selectedDay, period: period, calendar: calendar, now: now())
        
    }
    
    // « 3 séances · 135 min »
    var previewText: String {
        
        let summary = preview?.summary ?? .zero
        
        return summary.sessions == 0 ? "Aucune séance sur cette période." : "\(summary.sessions) \(summary.sessions > 1 ? "séances" : "séance") · \(summary.minutes) min"
        
    }
    
    // Types des séances de la période, sans doublon, dans l'ordre de la liste
    var previewTypes: [ActivityTypeResponse] {
        
        var seen = Set<UUID>()
        
        return (preview?.activities ?? []).map(\.activityType).filter { seen.insert($0.id).inserted }
        
    }
    
    // MARK: - Intentions
    
    //Charger les jours notés du mois, puis l'aperçu de la période
    func load() async {
        
        await loadMonth()
        await loadPreview()
        
    }
    
    //Mois précédent (ou suivant, jamais après le mois en cours) et ses jours notés
    func showMonth(offset: Int) async {
        
        guard offset < 0 || canGoNext, let newMonth = calendar.date(byAdding: .month, value: offset, to: month) else { return }
        
        month = newMonth
        await loadMonth()
        
    }
    
    //Toucher un jour (jamais un jour futur) : la période se recalcule autour de lui ; retoucher le même jour après une erreur recharge
    func select(_ date: Date) async {
        
        let day = calendar.startOfDay(for: date)
        
        guard day <= today, day != selectedDay || previewError != nil else { return }
        
        selectedDay = day
        await loadPreview()
        
    }
    
    //Jour, semaine ou mois autour du jour touché
    func select(period: ActivityPeriod) async {
        
        guard period != self.period else { return }
        
        self.period = period
        await loadPreview()
        
    }
    
    private func loadMonth() async {
        
        let requested = month
        
        // Sans les points, le calendrier reste utilisable : pas de message
        guard let days = try? await mealService.fetchCalendar(month: requested), requested == month else { return }
        
        markedDays = Dictionary(days.map { ($0.date, $0) }, uniquingKeysWith: { first, _ in first })
        
    }
    
    private func loadPreview() async {
        
        let requested = (selectedDay, period)
        isLoadingPreview = true
        previewError = nil
        
        defer { if requested == (selectedDay, period) { isLoadingPreview = false } }
        
        do {
            
            let history = try await activityService.fetchActivities(day: requested.0, period: requested.1, typeID: nil, minDuration: nil, sort: .dateDesc)
            
            guard requested == (selectedDay, period) else { return }
            
            preview = history
            
        } catch {
            
            guard requested == (selectedDay, period), !Task.isCancelled else { return }
            
            preview = nil
            previewError = (error as? APIError)?.message ?? APIError.invalidResponse.message
            
        }
        
    }
    
}
