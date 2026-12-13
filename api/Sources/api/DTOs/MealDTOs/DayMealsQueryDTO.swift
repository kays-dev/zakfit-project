// Paramètres de la journée de repas : jour et fuseau de l'iPhone (ADR-0010), filtres par type de repas et par calories.

import Vapor

struct DayMealsQueryDTO: Content {
    
    // Jour au format AAAA-MM-JJ ; absent : aujourd'hui
    var date: String?
    // Fuseau de l'iPhone (ex. Europe/Paris) ; absent : UTC
    var tz: String?
    var mealType: String?
    // Calories minimales d'un repas (ex. 500) : lues en texte pour nommer le champ si elles sont illisibles (ADR-0017)
    var minKcal: String?
    
    // Jour (minuit UTC, comme les repas), bornes de la journée dans le fuseau de l'iPhone (pour les activités), calories minimales
    func validate() throws -> (day: Date, start: Date, end: Date, minKcal: Double?) {
        
        guard let timeZone = TimeZone(identifier: tz ?? "UTC") else { throw MealError.invalidQuery("Fuseau horaire inconnu") }
        
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        
        // Sans date : aujourd'hui dans le fuseau de l'iPhone
        let today = local.dateComponents([.year, .month, .day], from: Date())
        let text = date ?? String(format: "%04d-%02d-%02d", today.year ?? 0, today.month ?? 0, today.day ?? 0)
        
        guard let day = try? GoalDay.day(from: text) else { throw MealError.invalidQuery("Date au format AAAA-MM-JJ") }
        
        let kcal = try minKcal.map { text in
            
            guard let value = Double(text), value >= 0, value.isFinite else { throw MealError.invalidQuery("Calories minimales : un nombre positif") }
            
            return value
            
        }
        
        // Même jour du calendrier, compté dans le fuseau de l'iPhone
        
        guard let start = local.date(from: utc.dateComponents([.year, .month, .day], from: day)),
              let end = local.date(byAdding: .day, value: 1, to: start) else {
            
            throw MealError.invalidQuery("Date au format AAAA-MM-JJ")
            
        }
        
        return (day, start, end, kcal)
        
    }
    
}
