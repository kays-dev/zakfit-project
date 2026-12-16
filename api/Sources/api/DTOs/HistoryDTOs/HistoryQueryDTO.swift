// Paramètres de l'historique : premier et dernier jour de la période (AAAA-MM-JJ) et fuseau de l'iPhone (ADR-0010).

import Vapor

struct HistoryQueryDTO: Content {
    
    var from: String?
    var to: String?
    // Fuseau de l'iPhone (ex. Europe/Paris) ; absent : UTC
    var tz: String?
    
    // Jours de la période, bornes en minuit UTC (repas, objectifs) et dans le fuseau de l'iPhone (séances) ; un an au plus (366 jours)
    func validate() throws -> (days: [String], utcStart: Date, utcEnd: Date, localStart: Date, localEnd: Date, calendar: Calendar) {
        
        guard let timeZone = TimeZone(identifier: tz ?? "UTC") else { throw HistoryError.invalidQuery("Fuseau horaire inconnu") }
        
        guard let from, let to, from.count == 10, to.count == 10,
              let start = try? GoalDay.day(from: from), let last = try? GoalDay.day(from: to) else {
            
            throw HistoryError.invalidQuery("Dates au format AAAA-MM-JJ")
            
        }
        
        guard last >= start else { throw HistoryError.invalidQuery("La fin de la période est avant son début") }
        
        let utc = GoalDay.utcCalendar
        let count = (utc.dateComponents([.day], from: start, to: last).day ?? 0) + 1
        
        guard count <= 366 else { throw HistoryError.invalidQuery("Période d'un an au plus") }
        
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        
        guard let utcEnd = utc.date(byAdding: .day, value: 1, to: last),
              let localStart = local.date(from: utc.dateComponents([.year, .month, .day], from: start)),
              let localEnd = local.date(from: utc.dateComponents([.year, .month, .day], from: utcEnd)) else {
            
            throw HistoryError.invalidQuery("Dates au format AAAA-MM-JJ")
            
        }
        
        let days = (0..<count).compactMap { utc.date(byAdding: .day, value: $0, to: start) }.map { GoalDay.text(from: $0, in: utc) }
        
        return (days, start, utcEnd, localStart, localEnd, local)
        
    }
    
}
