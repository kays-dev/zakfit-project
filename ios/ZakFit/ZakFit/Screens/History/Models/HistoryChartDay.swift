// Jour d'un graphique de l'Historique : rang dans la période, repère de l'axe, valeurs des graphiques par jour.

import Foundation

struct HistoryChartDay: Identifiable, Equatable {
    
    // Rang du jour dans la période (0 = premier jour)
    let id: Int
    // « L », « M »… en semaine ; « 1 », « 8 »… en mois ; vide entre deux repères
    let label: String
    // Après aujourd'hui : ni courbe ni cumul, barre vide
    let isFuture: Bool
    let kcal: Double
    let minutes: Int
    // Kcal brûlées du premier jour jusqu'à celui-ci
    let burnedTotal: Int
    // Objectifs de ce jour-là (lus par VoiceOver avec la valeur)
    let calorieGoal: Int?
    let minutesGoal: Int?
    // VoiceOver : « Jeudi 11 décembre »
    let accessibilityLabel: String
    
}
