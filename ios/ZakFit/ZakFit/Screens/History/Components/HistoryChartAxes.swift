// Habillage commun des graphiques par jour de l'Historique : initiale ou numéro sous chaque jour (jour touché en gras), valeur de l'objectif à gauche de sa ligne, échelles, toucher d'un jour (doigt ou VoiceOver).

import Charts
import SwiftUI

struct HistoryChartAxes: ViewModifier {
    
    let days: [HistoryChartDay]
    let selectedIndex: Int?
    let goalLabel: Int?
    let top: Double
    // Bulle du jour touché et hauteur de sa valeur (au-dessus du point ou de la barre)
    let tooltip: String?
    let tooltipValue: Double?
    // VoiceOver : le graphique se lit d'un bloc (titre, puis jour touché et sa valeur) ; balayer vers le haut ou le bas passe au jour suivant ou précédent
    let accessibilityLabel: String
    let accessibilityValue: String
    let onTouch: (Int) -> Void
    let onAdjust: (Bool) -> Void
    
    func body(content: Content) -> some View {
        
        content
            .chartXScale(domain: HistoryChartScale.domain(count: days.count))
            .chartYScale(domain: 0...top)
            // Axe natif masqué : il décale les initiales vers la droite ; elles sont posées sous leur jour, plus bas
            .chartXAxis(.hidden)
            .chartYAxis {
                
                AxisMarks(position: .leading, values: goalLabel.map { [$0] } ?? []) { value in
                    
                    AxisValueLabel {
                        
                        if let goal = value.as(Int.self) {
                            
                            Text("\(goal)")
                                .zakfitFont(Styles.font)
                                .foregroundStyle(Styles.color)
                                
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
                            
                        // Bulle centrée au-dessus de la valeur, gardée dans la largeur du graphique
                        if let tooltip, let selectedIndex, let tooltipValue, let x = proxy.position(forX: selectedIndex), let y = proxy.position(forY: tooltipValue) {
                            
                            Color.clear
                                .frame(width: Styles.none, height: Styles.none)
                                .overlay(alignment: .bottom) { ChartTooltip(value: tooltip).fixedSize() }
                                .position(x: frame.origin.x + min(max(x, Styles.tooltipHalfWidth), frame.width - Styles.tooltipHalfWidth), y: frame.origin.y + y - Styles.tooltipSpacing)
                                .accessibilityHidden(true)
                                
                        }
                        
                        ForEach(days) { day in
                            
                            if let x = proxy.position(forX: day.id), !day.label.isEmpty {
                                
                                Text(day.label)
                                    .zakfitFont(Styles.font)
                                    .fontWeight(day.id == selectedIndex ? .bold : nil)
                                    .foregroundStyle(day.id == selectedIndex ? Styles.selectedColor : Styles.color)
                                    .fixedSize()
                                    .position(x: frame.origin.x + x, y: frame.maxY + Styles.labelOffset)
                                    .accessibilityHidden(true)
                                    
                            }
                            
                        }
                        
                    }
                    
                }
                
            }
            .padding(.bottom, Styles.labelSpace)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(accessibilityValue)
            .accessibilityHint("Balaie vers le haut ou le bas pour choisir un jour")
            .accessibilityAdjustableAction { direction in
                
                switch direction {
                    
                case .increment : onAdjust(true)
                case .decrement : onAdjust(false)
                @unknown default : break
                
                }
                
            }
            
    }
    
}

extension View {
    
    //Axes, échelles et toucher d'un graphique par jour de l'Historique
    func historyChartAxes(days: [HistoryChartDay], selectedIndex: Int?, goalLabel: Int?, top: Double, tooltip: String?, tooltipValue: Double?, accessibilityLabel: String, accessibilityValue: String, onTouch: @escaping (Int) -> Void, onAdjust: @escaping (Bool) -> Void) -> some View {
        
        modifier(HistoryChartAxes(days: days, selectedIndex: selectedIndex, goalLabel: goalLabel, top: top, tooltip: tooltip, tooltipValue: tooltipValue, accessibilityLabel: accessibilityLabel, accessibilityValue: accessibilityValue, onTouch: onTouch, onAdjust: onAdjust))
        
    }
    
}

fileprivate struct Styles {
    
    // Place des initiales sous le graphique (axe masqué), et leur centre
    static let none = AppToken.Spacing.none
    // Bulle : à 12 pt au-dessus de la valeur (au-dessus du point de 14 pt), jamais coupée sur les bords (moitié d'une bulle « 1060 kcal »)
    static let tooltipSpacing = AppToken.Spacing.s
    static let tooltipHalfWidth = AppToken.Scale.primitive32
    static let labelSpace = AppToken.Spacing.xl
    static let labelOffset = AppToken.Spacing.xl / 2 + AppToken.Spacing.xs3
    static let font = AppFont.Text.axis
    static let color = AppColor.Text.tertiary
    static let selectedColor = AppColor.Text.primary
    
}
