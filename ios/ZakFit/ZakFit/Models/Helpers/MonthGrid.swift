// Grille d'un mois pour MonthCalendar (modales « Choisir un jour » et « Choisir une période ») et bande des jours du Résumé : semaines du lundi au dimanche, jours notés, période surlignée (jusqu'à aujourd'hui).

import Foundation

enum MonthGrid {
    
    //Semaines du mois (nil hors du mois) ; le calendrier doit commencer le lundi
    static func weeks(month: Date, selectedDay: Date, today: Date, markedDays: [String: CalendarDayResponse], period: DateInterval? = nil, calendar: Calendar) -> [[CalendarDay?]] {
        
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        
        let leading = (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7
        
        var cells: [CalendarDay?] = Array(repeating: nil, count: leading)
        
        for number in range {
            
            guard let date = calendar.date(byAdding: .day, value: number - 1, to: month) else { continue }
            
            let marks = markedDays[key(for: date, calendar: calendar)]
            let labels = [DayTitle.text(for: date, calendar: calendar), marks?.hasMeals == true ? "repas saisis" : nil, marks?.hasActivity == true ? "activité" : nil, date == today ? "aujourd'hui" : nil]
            
            cells.append(CalendarDay(date: date, number: number, isSelected: date == selectedDay, isToday: date == today, isDisabled: date > today, hasMeals: marks?.hasMeals ?? false, hasActivity: marks?.hasActivity ?? false, accessibilityLabel: labels.compactMap { $0 }.joined(separator: ", "), isInPeriod: period?.contains(date) == true && date < (period?.end ?? date) && date <= today))
            
        }
        
        cells += Array(repeating: nil, count: (7 - cells.count % 7) % 7)
        
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
        
    }
    
    //Bande des jours : du lundi au dimanche de la semaine du jour choisi, avec leur initiale ; les jours après aujourd'hui sont indisponibles
    static func week(of selectedDay: Date, today: Date, markedDays: [String: CalendarDayResponse], calendar: Calendar) -> [CalendarDay] {
        
        var calendar = calendar
        calendar.firstWeekday = 2
        
        guard let start = calendar.dateInterval(of: .weekOfYear, for: selectedDay)?.start else { return [] }
        
        return ["L", "M", "M", "J", "V", "S", "D"].enumerated().compactMap { index, letter in
            
            guard let date = calendar.date(byAdding: .day, value: index, to: start) else { return nil }
            
            let marks = markedDays[key(for: date, calendar: calendar)]
            let isToday = calendar.isDate(date, inSameDayAs: today)
            let labels = [DayTitle.text(for: date, calendar: calendar), marks?.hasMeals == true ? "repas saisis" : nil, marks?.hasActivity == true ? "activité" : nil, isToday ? "aujourd'hui" : nil]
            
            return CalendarDay(date: date, number: calendar.component(.day, from: date), isSelected: calendar.isDate(date, inSameDayAs: selectedDay), isToday: isToday, isDisabled: date > calendar.startOfDay(for: today), hasMeals: marks?.hasMeals ?? false, hasActivity: marks?.hasActivity ?? false, accessibilityLabel: labels.compactMap { $0 }.joined(separator: ", "), letter: letter)
            
        }
        
    }
    
    //Clé d'un jour : AAAA-MM-JJ dans le fuseau du calendrier (celle de l'API)
    static func key(for date: Date, calendar: Calendar) -> String {
        
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        
        return String(format: "%04d-%02d-%02d", day.year ?? 0, day.month ?? 0, day.day ?? 0)
        
    }
    
}
