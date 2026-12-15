// Paramètres de la synthèse du tableau de bord : jour et fuseau de l'iPhone (ADR-0010).

import Vapor

struct SummaryQueryDTO: Content {
    
    // Jour au format AAAA-MM-JJ ; absent : aujourd'hui
    var date: String?
    // Fuseau de l'iPhone (ex. Europe/Paris) ; absent : UTC
    var tz: String?
    
    // Jour (minuit UTC, comme les repas et les objectifs), bornes du jour et de sa semaine (du lundi au dimanche) dans le fuseau de l'iPhone
    func validate() throws -> (day: Date, start: Date, end: Date, weekStart: Date, weekEnd: Date) {
        
        guard let timeZone = TimeZone(identifier: tz ?? "UTC") else { throw UserError.invalidQuery("Fuseau horaire inconnu") }
        
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        local.firstWeekday = 2
        
        // Sans date : aujourd'hui dans le fuseau de l'iPhone
        let text = date ?? GoalDay.text(from: Date(), in: local)
        
        guard let day = try? GoalDay.day(from: text),
              let reference = local.date(from: GoalDay.utcCalendar.dateComponents([.year, .month, .day], from: day)),
              let today = local.dateInterval(of: .day, for: reference),
              let week = local.dateInterval(of: .weekOfYear, for: reference) else {
            
            throw UserError.invalidQuery("Date au format AAAA-MM-JJ")
            
        }
        
        return (day, today.start, today.end, week.start, week.end)
        
    }
    
}
