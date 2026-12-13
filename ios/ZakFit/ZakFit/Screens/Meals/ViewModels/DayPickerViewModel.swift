// Choisir un jour (modale de l'écran Repas) : mois affiché avec ses jours notés, jour touché et son aperçu (kcal sur l'objectif, repas notés).

import Foundation
import Observation

@MainActor
@Observable
final class DayPickerViewModel {
    
    // MARK: - État
    private(set) var isLoadingPreview = false
    private(set) var previewError: String?
    
    // MARK: - Données
    // Premier jour du mois affiché
    private(set) var month: Date
    private(set) var selectedDay: Date
    private(set) var markedDays: [String: CalendarDayResponse] = [:]
    private(set) var preview: DayMealsResponse?
    
    private let service: any MealServicing
    private let calendar: Calendar
    private let now: () -> Date
    
    init(service: any MealServicing, day: Date, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        
        // Semaines du lundi au dimanche
        var calendar = calendar
        calendar.firstWeekday = 2
        
        self.service = service
        self.calendar = calendar
        self.now = now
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
    
    // Semaines du mois, du lundi au dimanche ; nil hors du mois
    var weeks: [[CalendarDay?]] {
        
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        
        let leading = (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7
        let today = calendar.startOfDay(for: now())
        
        var cells: [CalendarDay?] = Array(repeating: nil, count: leading)
        
        for number in range {
            
            guard let date = calendar.date(byAdding: .day, value: number - 1, to: month) else { continue }
            
            let marks = markedDays[Self.key(for: date, calendar: calendar)]
            let labels = [DayTitle.text(for: date, calendar: calendar), marks?.hasMeals == true ? "repas saisis" : nil, marks?.hasActivity == true ? "activité" : nil, date == today ? "aujourd'hui" : nil]
            
            cells.append(CalendarDay(date: date, number: number, isSelected: date == selectedDay, isToday: date == today, isDisabled: date > today, hasMeals: marks?.hasMeals ?? false, hasActivity: marks?.hasActivity ?? false, accessibilityLabel: labels.compactMap { $0 }.joined(separator: ", ")))
            
        }
        
        cells += Array(repeating: nil, count: (7 - cells.count % 7) % 7)
        
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
        
    }
    
    // Jour de l'iPhone (bouton « Aujourd'hui »)
    var today: Date {
        
        calendar.startOfDay(for: now())
        
    }
    
    // Libellé de l'aperçu : « Lundi 1er décembre »
    var previewTitle: String {
        
        DayTitle.text(for: selectedDay, calendar: calendar)
        
    }
    
    // « 1420 / 1850 kcal », ou « 1420 kcal » sans objectif ce jour-là
    var previewKcalText: String {
        
        let consumed = Int((preview?.total.kcal ?? 0).rounded())
        
        return preview?.goal.map { "\(consumed) / \($0.dailyCalories) kcal" } ?? "\(consumed) kcal"
        
    }
    
    var previewProgress: Double {
        
        guard let preview, let goal = preview.goal, goal.dailyCalories > 0 else { return 0 }
        
        return min(preview.total.kcal / Double(goal.dailyCalories), 1)
        
    }
    
    // Repas notés ce jour-là, dans l'ordre de la journée
    var previewMeals: [MealType] {
        
        preview?.meals.map(\.mealType) ?? []
        
    }
    
    // MARK: - Intentions
    
    //Charger les jours notés du mois, puis l'aperçu du jour choisi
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
    
    //Toucher un jour (jamais un jour futur) : son aperçu se charge ; retoucher le même jour après une erreur le recharge
    func select(_ date: Date) async {
        
        let day = calendar.startOfDay(for: date)
        
        guard day <= today, day != selectedDay || previewError != nil else { return }
        
        selectedDay = day
        await loadPreview()
        
    }
    
    private func loadMonth() async {
        
        let requested = month
        
        // Sans les points, le calendrier reste utilisable : pas de message
        guard let days = try? await service.fetchCalendar(month: requested), requested == month else { return }
        
        markedDays = Dictionary(days.map { ($0.date, $0) }, uniquingKeysWith: { first, _ in first })
        
    }
    
    private func loadPreview() async {
        
        let requested = selectedDay
        isLoadingPreview = true
        previewError = nil
        
        defer { if requested == selectedDay { isLoadingPreview = false } }
        
        do {
            
            let day = try await service.fetchDay(requested, mealType: nil, minKcal: nil)
            
            guard requested == selectedDay else { return }
            
            preview = day
            
        } catch {
            
            guard requested == selectedDay, !Task.isCancelled else { return }
            
            preview = nil
            previewError = (error as? APIError)?.message ?? APIError.invalidResponse.message
            
        }
        
    }
    
    //Clé d'un jour : AAAA-MM-JJ dans le fuseau du calendrier (celle de l'API)
    private static func key(for date: Date, calendar: Calendar) -> String {
        
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        
        return String(format: "%04d-%02d-%02d", day.year ?? 0, day.month ?? 0, day.day ?? 0)
        
    }
    
}
