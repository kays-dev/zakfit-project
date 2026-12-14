// Barre d'un jour du graphique « Activité par jour (min) » : initiale, minutes, jour mis en avant (le jour choisi).

import Foundation

struct WeekBar: Identifiable, Equatable {
    
    // Rang du jour dans la semaine (0 = lundi)
    let id: Int
    let letter: String
    let minutes: Int
    let isHighlighted: Bool
    // VoiceOver : « Lundi 8 décembre, 30 minutes »
    let accessibilityLabel: String
    
}
