// Titres d'une période de séances : « Cette semaine », « Semaine du 8 décembre », « Semaine du 8 au 14 décembre », « Lundi 8 décembre », « Décembre ».

import Foundation

enum PeriodTitle {
    
    //Période en cours ou passée, en quelques mots (sous le titre, ligne du nombre de séances)
    static func label(day: Date, period: ActivityPeriod, calendar: Calendar, now: Date) -> String {
        
        let isCurrent = calendar.dateInterval(of: period.component, for: day)?.contains(now) == true
        
        switch period {
        
        case .day : return isCurrent ? "Aujourd'hui" : DayTitle.text(for: day, calendar: calendar)
        case .week : return isCurrent ? "Cette semaine" : "Semaine du \(DayTitle.dayMonth(for: weekStart(of: day, calendar: calendar), calendar: calendar, now: now))"
        case .month : return isCurrent ? "Ce mois-ci" : DayTitle.month(for: day, calendar: calendar, now: now)
            
        }
        
    }
    
    //Période en toutes lettres (aperçu de la modale) : « Semaine du 8 au 14 décembre », « Semaine du 29 décembre au 4 janvier »
    static func range(day: Date, period: ActivityPeriod, calendar: Calendar, now: Date) -> String {
        
        switch period {
        
        case .day : return DayTitle.text(for: day, calendar: calendar)
        case .month : return DayTitle.month(for: day, calendar: calendar, now: now)
        case .week :
            
            let start = weekStart(of: day, calendar: calendar)
            let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
            let sameMonth = calendar.isDate(start, equalTo: end, toGranularity: .month)
            let first = sameMonth ? (calendar.component(.day, from: start) == 1 ? "1er" : "\(calendar.component(.day, from: start))") : DayTitle.dayMonth(for: start, calendar: calendar, now: now)
            
            return "Semaine du \(first) au \(DayTitle.dayMonth(for: end, calendar: calendar, now: now))"
            
        }
        
    }
    
    //Lundi de la semaine du jour (le calendrier doit commencer le lundi)
    static func weekStart(of day: Date, calendar: Calendar) -> Date {
        
        calendar.dateInterval(of: .weekOfYear, for: day)?.start ?? day
        
    }
    
}
