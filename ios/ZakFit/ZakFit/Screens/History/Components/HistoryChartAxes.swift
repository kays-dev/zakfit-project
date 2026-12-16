// Réglages communs aux graphiques par jour de l'Historique : initiale ou numéro sous chaque jour (jour touché en gras), valeur de l'objectif à gauche de sa ligne, échelles, toucher d'un jour.

import Charts
import SwiftUI

extension View {
    
    //Axes, échelles et toucher : un jour par repère, de 0 au haut de l'échelle ; la première valeur d'objectif s'écrit au bout gauche de sa ligne
    func historyChartAxes(days: [HistoryChartDay], selectedIndex: Int?, goalLabel: Int?, top: Double, onTouch: @escaping (Int) -> Void) -> some View {
        
        self
            .chartXScale(domain: HistoryChartStyles.domain(count: days.count))
            .chartYScale(domain: 0...top)
            // Axe natif masqué : il décale les initiales vers la droite ; elles sont posées sous leur jour, plus bas
            .chartXAxis(.hidden)
            .chartYAxis {
                
                AxisMarks(position: .leading, values: goalLabel.map { [$0] } ?? []) { value in
                    
                    AxisValueLabel {
                        
                        if let goal = value.as(Int.self) {
                            
                            Text("\(goal)")
                                .zakfitFont(HistoryChartStyles.axisFont)
                                .foregroundStyle(HistoryChartStyles.axisColor)
                                
                        }
                        
                    }
                    
                }
                
            }
            .chartOverlay { proxy in
                
                // Toucher un jour : le repère le plus proche du doigt ; initiales centrées sous leur jour
                GeometryReader { geometry in
                    
                    if let plot = proxy.plotFrame {
                        
                        let frame = geometry[plot]
                        
                        Rectangle()
                            .fill(.clear)
                            .contentShape(Rectangle())
                            .onTapGesture { location in
                                
                                guard let x: Double = proxy.value(atX: location.x - frame.origin.x) else { return }
                                
                                onTouch(Int(x.rounded()))
                                
                            }
                            
                        ForEach(days) { day in
                            
                            if let x = proxy.position(forX: day.id), !day.label.isEmpty {
                                
                                Text(day.label)
                                    .zakfitFont(HistoryChartStyles.axisFont)
                                    .fontWeight(day.id == selectedIndex ? .bold : nil)
                                    .foregroundStyle(day.id == selectedIndex ? HistoryChartStyles.selectedColor : HistoryChartStyles.axisColor)
                                    .fixedSize()
                                    .position(x: frame.origin.x + x, y: frame.maxY + HistoryChartStyles.labelSpace / 2 + HistoryChartStyles.annotationSpacing)
                                    .accessibilityHidden(true)
                                    
                            }
                            
                        }
                        
                    }
                    
                }
                
            }
            .padding(.bottom, HistoryChartStyles.labelSpace)
            
    }
    
}

// Réglages partagés par les graphiques de l'Historique
enum HistoryChartStyles {
    
    static let axisFont = AppFont.Text.axis
    static let axisColor = AppColor.Text.tertiary
    static let selectedColor = AppColor.Text.primary
    static let goalColor = AppColor.Text.tertiary
    static let baseline = AppColor.Border.divider
    static let markerColor = AppColor.Text.tertiary
    static let markerWidth = AppToken.Border.thin
    static let baselineWidth = AppToken.Border.thin
    // Objectif : pointillés 4 / 4 de 1,5 pt (maquette)
    static let goalStyle = StrokeStyle(lineWidth: AppToken.Border.goalLine, dash: [AppToken.Scale.primitive4, AppToken.Scale.primitive4])
    static let annotationSpacing = AppToken.Spacing.xs3
    // Place des initiales sous le graphique (axe masqué)
    static let labelSpace = AppToken.Spacing.xl
    // Réglages du graphique (calcul, pas du design) : place au-dessus de la plus haute valeur pour la bulle
    static let headroom = 1.25
    
    //Un jour par repère entier, centré dans sa colonne
    static func domain(count: Int) -> ClosedRange<Double> {
        
        -0.5...(Double(max(count, 1)) - 0.5)
        
    }
    
    //Haut de l'échelle : la plus haute valeur ou le plus haut objectif, avec de la place pour la bulle
    static func top(values: [Double], goals: [Int]) -> Double {
        
        max((values + goals.map(Double.init)).max() ?? 0, 1) * headroom
        
    }
    
}
