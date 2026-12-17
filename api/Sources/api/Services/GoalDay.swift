// Jours des objectifs et des repas, partagés par les DTO et les contrôleurs.

import Foundation

// Comptés en UTC, l'app envoie le jour de l'iPhone à midi UTC (ADR-0010)
enum GoalDay {
    
    static func startOfDay(_ date: Date) -> Date {
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        
        return calendar.startOfDay(for: date)
        
    }
    
    //Jour demandé en paramètre « date » (AAAA-MM-JJ) ; absent : aujourd'hui
    static func day(from text: String?) throws -> Date {
        
        guard let text else { return startOfDay(Date()) }
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        
        guard let date = formatter.date(from: text) else {
            
            throw GoalError.invalidDate
            
        }
        
        return date
        
    }
    
    //Journée d'un repas (B08) : de minuit UTC inclus au lendemain minuit exclu, quelle que soit l'heure enregistrée
    static func mealDayRange(_ date: Date) -> (start: Date, end: Date) {
        
        let start = startOfDay(date)
        
        // Un jour UTC n'a pas de changement d'heure : 24 h en repli
        return (start, utcCalendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400))
        
    }
    
    // Calendrier en UTC : le jour stocké des repas et des objectifs
    static var utcCalendar: Calendar {
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        
        return calendar
        
    }
    
    //Jour au format AAAA-MM-JJ, compté dans le fuseau du calendrier donné
    static func text(from date: Date, in calendar: Calendar) -> String {
        
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        
        return String(format: "%04d-%02d-%02d", day.year ?? 0, day.month ?? 0, day.day ?? 0)
        
    }
    
}
