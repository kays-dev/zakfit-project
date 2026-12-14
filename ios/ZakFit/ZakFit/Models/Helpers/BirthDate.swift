// Règle de la date de naissance, partagée par l'inscription et le Profil : âge entre 15 et 100 ans, compté comme l'API ; bornes et date de départ du sélecteur.

import Foundation

enum BirthDate {
    
    static let ageMessage = "Tu dois avoir entre 15 et 100 ans."
    // Âges acceptés (comme l'API)
    static let ages = 15...100
    // Année affichée à l'ouverture du sélecteur
    static let defaultYear = 2000
    
    //Dates proposées par le sélecteur : de 100 ans à 15 ans, jours comptés en UTC comme l'API, affichés au même jour sur l'iPhone
    static func range(now: Date = Date(), calendar: Calendar = .current) -> ClosedRange<Date> {
        
        let oldest = localDay(utcCalendar.date(byAdding: .year, value: -ages.upperBound, to: now) ?? now, calendar: calendar)
        let youngest = localDay(utcCalendar.date(byAdding: .year, value: -ages.lowerBound, to: now) ?? now, calendar: calendar)
        
        return calendar.startOfDay(for: oldest)...youngest
        
    }
    
    //Date de départ du sélecteur : le jour et le mois d'aujourd'hui, en 2000 (bissextile : le 29 février existe)
    static func defaultDate(now: Date = Date(), calendar: Calendar = .current) -> Date {
        
        var day = calendar.dateComponents([.month, .day], from: now)
        day.year = defaultYear
        day.hour = 12
        
        return calendar.date(from: day) ?? now
        
    }
    
    //Jour choisi dans le fuseau de l'iPhone, envoyé à midi UTC : l'API et l'app comptent le même âge
    static func noonUTC(_ date: Date) -> Date {
        
        let day = Calendar.current.dateComponents([.year, .month, .day], from: date)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        
        return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? date
        
    }
    
    //Jour renvoyé par l'API (minuit UTC) ramené au même jour dans le fuseau de l'iPhone, pour le sélecteur de date
    static func localDay(_ date: Date, calendar: Calendar = .current) -> Date {
        
        let day = utcCalendar.dateComponents([.year, .month, .day], from: date)
        
        return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? date
        
    }
    
    //Message à afficher sous le champ (nil = âge correct) : même calcul que l'API, âge compté en UTC depuis le jour de naissance
    static func message(for birthDate: Date, now: Date = Date()) -> String? {
        
        let age = utcCalendar.dateComponents([.year], from: utcCalendar.startOfDay(for: noonUTC(birthDate)), to: now).year ?? 0
        
        return ages.contains(age) ? nil : ageMessage
        
    }
    
    private static var utcCalendar: Calendar {
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        
        return calendar
        
    }
    
}
