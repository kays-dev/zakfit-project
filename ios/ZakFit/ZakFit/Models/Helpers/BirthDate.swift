// Règle de la date de naissance, partagée par l'inscription et le Profil : âge entre 15 et 100 ans, compté comme l'API.

import Foundation

enum BirthDate {
    
    static let ageMessage = "Tu dois avoir entre 15 et 100 ans."
    
    //Jour choisi dans le fuseau de l'iPhone, envoyé à midi UTC : l'API et l'app comptent le même âge
    static func noonUTC(_ date: Date) -> Date {
        
        let day = Calendar.current.dateComponents([.year, .month, .day], from: date)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        
        return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? date
        
    }
    
    //Jour renvoyé par l'API (minuit UTC) ramené au même jour dans le fuseau de l'iPhone, pour le sélecteur de date
    static func localDay(_ date: Date) -> Date {
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        
        return Calendar.current.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? date
        
    }
    
    //Message à afficher sous le champ (nil = âge correct) : même calcul que l'API, âge compté en UTC
    static func message(for birthDate: Date) -> String? {
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let age = calendar.dateComponents([.year], from: noonUTC(birthDate), to: Date()).year ?? 0
        
        return (15...100).contains(age) ? nil : ageMessage
        
    }
    
}
