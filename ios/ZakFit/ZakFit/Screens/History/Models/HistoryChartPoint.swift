// Point d'un graphique de l'Historique : un jour de la période, une heure ou un type de repas du jour seul ; repère de l'axe et valeurs des graphiques.

import Foundation

struct HistoryChartPoint: Identifiable, Equatable {
    
    // Rang du point (0 = premier jour, minuit, petit-déjeuner)
    let id: Int
    // « L », « M »… en semaine ; « 1 », « 8 »… en mois ; « 0 h », « 6 h »… sur un jour ; vide entre deux repères
    let label: String
    // Après aujourd'hui ou après l'heure actuelle : ni courbe ni cumul, barre vide
    let isFuture: Bool
    let kcal: Double
    let minutes: Int
    // Kcal brûlées du premier point jusqu'à celui-ci
    let burnedTotal: Int
    // Objectifs de ce jour-là (lus par VoiceOver avec la valeur)
    let calorieGoal: Int?
    let minutesGoal: Int?
    // VoiceOver : « Jeudi 11 décembre », « 18 h », « Déjeuner »
    let accessibilityLabel: String
    // Icône à la place du repère (type de repas)
    var icon: AppImage.Icon? = nil
    
}
