// Case d'un jour du calendrier ou de la bande des jours : numéro, choisi, aujourd'hui, indisponible (futur), points repas et activité, dans la période surlignée.

import Foundation

struct CalendarDay: Identifiable, Equatable {
    
    let date: Date
    let number: Int
    let isSelected: Bool
    let isToday: Bool
    let isDisabled: Bool
    let hasMeals: Bool
    let hasActivity: Bool
    // VoiceOver : « Lundi 1er décembre, repas saisis, activité »
    let accessibilityLabel: String
    // Jour de la période choisie (modale « Choisir une période ») : bande violette derrière
    var isInPeriod = false
    // Initiale du jour (« L », « M »…) : bande des jours du Résumé ; nil dans le calendrier du mois
    var letter: String?
    
    var id: Date { date }
    
}
