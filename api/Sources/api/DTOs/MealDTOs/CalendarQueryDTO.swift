// Paramètres du calendrier de l'écran Repas : mois (AAAA-MM) et fuseau de l'iPhone (ADR-0010).

import Vapor

struct CalendarQueryDTO: Content {
    
    var month: String?
    // Fuseau de l'iPhone (ex. Europe/Paris) ; absent : UTC
    var tz: String?
    
    // Bornes du mois : en minuit UTC pour les repas, dans le fuseau de l'iPhone pour les activités
    func validate() throws -> (utcStart: Date, utcEnd: Date, localStart: Date, localEnd: Date, calendar: Calendar) {
        
        guard let timeZone = TimeZone(identifier: tz ?? "UTC") else { throw MealError.invalidQuery("Fuseau horaire inconnu") }
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM"
        
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        
        guard let text = month, text.count == 7, let parsed = formatter.date(from: text) else {
            
            throw MealError.invalidQuery("Mois au format AAAA-MM")
            
        }
        
        let components = utc.dateComponents([.year, .month], from: parsed)
        
        guard let utcStart = utc.date(from: components), let utcEnd = utc.date(byAdding: .month, value: 1, to: utcStart),
              let localStart = local.date(from: components), let localEnd = local.date(byAdding: .month, value: 1, to: localStart) else {
            
            throw MealError.invalidQuery("Mois au format AAAA-MM")
            
        }
        
        return (utcStart, utcEnd, localStart, localEnd, local)
        
    }
    
}
