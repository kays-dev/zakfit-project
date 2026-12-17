// Habillage commun des graphiques de l'Historique : repère sous chaque point (initiale, numéro, heure ou icône ; point touché en gras), valeurs de l'échelle à gauche, valeur grisée au-dessus de chaque barre, échelles, toucher d'un point (doigt ou VoiceOver).

import Charts
import SwiftUI

struct HistoryChartAxes: ViewModifier {
    
    let points: [HistoryChartPoint]
    let selectedIndex: Int?
    // Valeurs écrites à gauche : l'objectif au bout de sa ligne, ou l'échelle (0, 15, 30, 45, 60)
    let axisValues: [Int]
    let top: Double
    // Bulle du point touché et hauteur de sa valeur (au-dessus du point ou de la barre)
    let tooltip: String?
    let tooltipValue: Double?
    // Valeur écrite au-dessus de chaque barre, en haut du graphique (calories par repas) ; nil : aucune
    let valueLabel: ((HistoryChartPoint) -> String?)?
    // VoiceOver : le graphique se lit d'un bloc (titre, puis point touché et sa valeur) ; balayer vers le haut ou le bas passe au point suivant ou précédent
    let accessibilityLabel: String
    let accessibilityValue: String
    let accessibilityHint: String
    let onTouch: (Int) -> Void
    let onAdjust: (Bool) -> Void
    
    @ScaledMetric(relativeTo: .caption) private var iconSize = AppToken.Size.iconMini
    
    func body(content: Content) -> some View {
        
        content
            .chartXScale(domain: HistoryChartScale.domain(count: points.count))
            .chartYScale(domain: 0...top)
            // Axe natif masqué : il décale les repères vers la droite ; ils sont posés sous leur point, plus bas
            .chartXAxis(.hidden)
            .chartYAxis {
                
                AxisMarks(position: .leading, values: axisValues) { value in
                    
                    AxisValueLabel {
                        
                        if let number = value.as(Int.self) {
                            
                            Text("\(number)")
                                .zakfitFont(Styles.font)
                                .foregroundStyle(Styles.color)
                                
                        }
                        
                    }
                    
                }
                
            }
            .chartOverlay { proxy in
                
                // Toucher un point : le repère le plus proche du doigt ; repères centrés sous leur point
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
                        
                        ForEach(points) { point in
                            
                            if let x = proxy.position(forX: point.id) {
                                
                                // Valeur grisée au-dessus de la barre
                                if let text = valueLabel?(point) {
                                    
                                    Text(text)
                                        .zakfitFont(Styles.font)
                                        .foregroundStyle(point.id == selectedIndex ? Styles.selectedColor : Styles.valueColor)
                                        .fixedSize()
                                        .position(x: frame.origin.x + x, y: frame.minY - Styles.labelOffset)
                                        .accessibilityHidden(true)
                                        
                                }
                                
                                label(of: point)
                                    .position(x: frame.origin.x + x, y: frame.maxY + Styles.labelOffset)
                                    .accessibilityHidden(true)
                                    
                            }
                            
                        }
                        
                    }
                    
                }
                
            }
            .padding(.top, valueLabel == nil ? Styles.none : Styles.labelSpace)
            .padding(.bottom, Styles.labelSpace)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(accessibilityValue)
            .accessibilityHint(accessibilityHint)
            .accessibilityAdjustableAction { direction in
                
                switch direction {
                    
                case .increment : onAdjust(true)
                case .decrement : onAdjust(false)
                @unknown default : break
                
                }
                
            }
            
    }
    
    // Repère sous le point : son icône, sinon son texte (rien entre deux repères)
    @ViewBuilder
    private func label(of point: HistoryChartPoint) -> some View {
        
        let isSelected = point.id == selectedIndex
        
        if let icon = point.icon {
            
            icon.image
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .foregroundStyle(isSelected ? Styles.selectedColor : Styles.valueColor)
                
        } else if !point.label.isEmpty {
            
            Text(point.label)
                .zakfitFont(Styles.font)
                .fontWeight(isSelected ? .bold : nil)
                .foregroundStyle(isSelected ? Styles.selectedColor : Styles.color)
                .fixedSize()
                
        }
        
    }
    
}

extension View {
    
    //Axes, échelles et toucher d'un graphique de l'Historique
    func historyChartAxes(points: [HistoryChartPoint], selectedIndex: Int?, axisValues: [Int], top: Double, tooltip: String?, tooltipValue: Double?, valueLabel: ((HistoryChartPoint) -> String?)? = nil, accessibilityLabel: String, accessibilityValue: String, accessibilityHint: String, onTouch: @escaping (Int) -> Void, onAdjust: @escaping (Bool) -> Void) -> some View {
        
        modifier(HistoryChartAxes(points: points, selectedIndex: selectedIndex, axisValues: axisValues, top: top, tooltip: tooltip, tooltipValue: tooltipValue, valueLabel: valueLabel, accessibilityLabel: accessibilityLabel, accessibilityValue: accessibilityValue, accessibilityHint: accessibilityHint, onTouch: onTouch, onAdjust: onAdjust))
        
    }
    
}

fileprivate struct Styles {
    
    // Place des repères sous le graphique (axe masqué), et leur centre ; même place pour les valeurs au-dessus des barres
    static let none = AppToken.Spacing.none
    // Bulle : à 12 pt au-dessus de la valeur (au-dessus du point de 14 pt), jamais coupée sur les bords (moitié d'une bulle « 1060 kcal »)
    static let tooltipSpacing = AppToken.Spacing.s
    static let tooltipHalfWidth = AppToken.Scale.primitive32
    static let labelSpace = AppToken.Spacing.xl
    static let labelOffset = AppToken.Spacing.xl / 2 + AppToken.Spacing.xs3
    static let font = AppFont.Text.axis
    static let color = AppColor.Text.tertiary
    // Valeurs au-dessus des barres et icônes des repas : gris secondaire (maquette « single-day »)
    static let valueColor = AppColor.Text.secondary
    static let selectedColor = AppColor.Text.primary
    
}
