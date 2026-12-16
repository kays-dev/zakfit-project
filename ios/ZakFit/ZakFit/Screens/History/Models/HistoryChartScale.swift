// Échelles des graphiques par jour de l'Historique : un jour par repère entier, hauteur avec de la place pour la bulle.

import Foundation

enum HistoryChartScale {
    
    // Place au-dessus de la plus haute valeur pour la bulle (25 %)
    private static let headroom = 1.25
    
    //Un jour par repère entier, centré dans sa colonne
    static func domain(count: Int) -> ClosedRange<Double> {
        
        -0.5...(Double(max(count, 1)) - 0.5)
        
    }
    
    //Haut de l'échelle : la plus haute valeur ou le plus haut objectif, avec de la place pour la bulle
    static func top(values: [Double], goals: [Int]) -> Double {
        
        max((values + goals.map(Double.init)).max() ?? 0, 1) * headroom
        
    }
    
}
