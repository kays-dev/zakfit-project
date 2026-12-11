// Jours des objectifs, partagés par le DTO et le contrôleur.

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
    
}
