// Date d'un jour en toutes lettres : « Lundi 1er décembre », « Vendredi 11 décembre » (le 1er du mois avec « er », plus naturel).

import Foundation

enum DayTitle {
    
    //Jour de la semaine, numéro (1er) et mois, dans le fuseau du calendrier donné
    static func text(for date: Date, calendar: Calendar = .current) -> String {
        
        let locale = Locale(identifier: "fr_FR")
        let weekday = date.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone).weekday(.wide))
        let month = date.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone).month(.wide))
        let day = calendar.component(.day, from: date)
        
        return "\(weekday.prefix(1).uppercased())\(weekday.dropFirst()) \(day == 1 ? "1er" : "\(day)") \(month)"
        
    }
    
    //Mois du calendrier : « Décembre » (l'année seulement si ce n'est pas celle d'aujourd'hui)
    static func month(for date: Date, calendar: Calendar = .current, now: Date = Date()) -> String {
        
        let style = Date.FormatStyle(locale: Locale(identifier: "fr_FR"), calendar: calendar, timeZone: calendar.timeZone)
        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
        let text = date.formatted(sameYear ? style.month(.wide) : style.month(.wide).year())
        
        return text.prefix(1).uppercased() + text.dropFirst()
        
    }
    
}
