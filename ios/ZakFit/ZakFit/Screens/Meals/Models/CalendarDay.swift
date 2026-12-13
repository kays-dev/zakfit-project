// Case d'un jour du calendrier : numéro, choisi, aujourd'hui, indisponible (futur), points repas et activité.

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
    
    var id: Date { date }
    
}
