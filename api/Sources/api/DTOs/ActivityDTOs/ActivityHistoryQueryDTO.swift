// Paramètres de l'historique des séances : jour de référence et période (jour, semaine, mois) dans le fuseau de l'iPhone (ADR-0010), filtres et tri.

import Vapor

struct ActivityHistoryQueryDTO: Content {
    
    // Période autour du jour de référence ; la semaine commence le lundi
    enum Period: String {
        
        case day
        case week
        case month
        
    }
    
    // Ordre de la liste : plus récentes d'abord par défaut
    enum Sort: String {
        
        case dateDesc = "date_desc"
        case dateAsc = "date_asc"
        case type
        case duration
        
    }
    
    // Jour de référence au format AAAA-MM-JJ ; absent : aujourd'hui
    var date: String?
    // Absente : la semaine
    var period: String?
    // Fuseau de l'iPhone (ex. Europe/Paris) ; absent : UTC
    var tz: String?
    // Identifiant du type d'activité
    var type: String?
    // Durée minimale en minutes : lue en texte pour nommer le champ si elle est illisible (ADR-0017)
    var minDuration: String?
    var sort: String?
    
    // Jour de référence (minuit UTC, comme les objectifs), bornes de la période et de sa semaine, calendrier de l'iPhone, filtres et tri
    func validate() throws -> (day: Date, start: Date, end: Date, weekStart: Date, weekEnd: Date, calendar: Calendar, typeID: UUID?, minDuration: Int?, sort: Sort) {
        
        guard let timeZone = TimeZone(identifier: tz ?? "UTC") else { throw ActivityError.invalidQuery("Fuseau horaire inconnu") }
        
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        local.firstWeekday = 2
        
        guard let period = Period(rawValue: period ?? Period.week.rawValue) else { throw ActivityError.invalidQuery("Période : jour, semaine ou mois") }
        guard let sort = Sort(rawValue: sort ?? Sort.dateDesc.rawValue) else { throw ActivityError.invalidQuery("Tri : date, type ou durée") }
        
        let typeID = try type.map { text in
            
            guard let id = UUID(uuidString: text) else { throw ActivityError.invalidQuery("Type d'activité à choisir dans la liste") }
            
            return id
            
        }
        
        let minutes = try minDuration.map { text in
            
            guard let value = Int(text), value > 0 else { throw ActivityError.invalidQuery("Durée minimale : un nombre de minutes positif") }
            
            return value
            
        }
        
        // Sans date : aujourd'hui dans le fuseau de l'iPhone
        let text = date ?? GoalDay.text(from: Date(), in: local)
        
        guard let day = try? GoalDay.day(from: text),
              let reference = local.date(from: GoalDay.utcCalendar.dateComponents([.year, .month, .day], from: day)),
              let week = local.dateInterval(of: .weekOfYear, for: reference) else {
            
            throw ActivityError.invalidQuery("Date au format AAAA-MM-JJ")
            
        }
        
        let interval: DateInterval? = switch period {
        
        case .day : local.dateInterval(of: .day, for: reference)
        case .week : week
        case .month : local.dateInterval(of: .month, for: reference)
            
        }
        
        guard let interval else { throw ActivityError.invalidQuery("Date au format AAAA-MM-JJ") }
        
        return (day, interval.start, interval.end, week.start, week.end, local, typeID, minutes, sort)
        
    }
    
}
