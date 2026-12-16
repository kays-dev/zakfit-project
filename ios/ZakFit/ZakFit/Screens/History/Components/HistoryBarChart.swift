// Barres des minutes par jour (ActivityBarChart) : capsule violette sur sa piste grise, objectif du jour en escalier pointillé ; jour touché en plein, les autres en transparence, bulle de ses minutes.

import Charts
import SwiftUI

struct HistoryBarChart: View {
    
    let days: [HistoryChartDay]
    let goals: [GoalStep]
    let selectedIndex: Int?
    let tooltip: String?
    let onTouch: (Int) -> Void
    
    @ScaledMetric(relativeTo: .caption) private var height = AppToken.Size.historyChart
    // Largeur du graphique : sur un mois, la barre prend une part de sa colonne
    @State private var chartWidth: CGFloat = 0
    
    var body: some View {
        
        let top = HistoryChartStyles.top(values: days.map { Double($0.minutes) }, goals: goals.map(\.value))
        // Semaine : barres de 30 pt (maquette) ; mois : la largeur suit le nombre de jours
        let width: MarkDimension = .fixed(days.count > 7 ? max(chartWidth / CGFloat(days.count) * Styles.monthRatio, AppToken.Border.thin) : Styles.barWidth)
        
        Chart {
            
            ForEach(days) { day in
                
                // Piste de toute la hauteur
                BarMark(x: .value("Jour", day.id), yStart: .value("Minutes", 0), yEnd: .value("Minutes", top), width: width)
                    .foregroundStyle(Styles.track)
                    .clipShape(Capsule())
                    .accessibilityHidden(true)
                    
                if day.minutes > 0 {
                    
                    BarMark(x: .value("Jour", day.id), yStart: .value("Minutes", 0), yEnd: .value("Minutes", day.minutes), width: width)
                        .foregroundStyle(Styles.bar.shadow(.inner(color: Styles.shine, radius: 0, x: 0, y: Styles.shineOffset)))
                        .opacity(selectedIndex == nil || selectedIndex == day.id ? 1 : AppToken.Opacity.dimmed)
                        .clipShape(Capsule())
                        .accessibilityLabel(day.accessibilityLabel)
                        .accessibilityValue("\(day.minutes) minutes")
                        
                }
                
            }
            
            ForEach(goals) { step in
                
                RuleMark(xStart: .value("Jour", Double(step.start) - 0.5), xEnd: .value("Jour", Double(step.end) + 0.5), y: .value("Objectif", step.value))
                    .foregroundStyle(HistoryChartStyles.goalColor)
                    .lineStyle(HistoryChartStyles.goalStyle)
                    // Marches suivantes : leur valeur au début de la marche (la première est à gauche, sur l'axe)
                    .annotation(position: .top, alignment: .leading, spacing: HistoryChartStyles.annotationSpacing) {
                        
                        if step.start > 0 {
                            
                            Text("\(step.value)")
                                .zakfitFont(HistoryChartStyles.axisFont)
                                .foregroundStyle(HistoryChartStyles.axisColor)
                                
                        }
                        
                    }
                    .accessibilityHidden(true)
                    
            }
            
            if let selectedIndex, let day = days.first(where: { $0.id == selectedIndex }) {
                
                // Bulle au-dessus de la barre du jour touché
                PointMark(x: .value("Jour", day.id), y: .value("Minutes", day.minutes))
                    .opacity(0)
                    .annotation(position: .top, spacing: HistoryChartStyles.annotationSpacing, overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                        
                        if let tooltip { ChartTooltip(value: tooltip) }
                        
                    }
                    .accessibilityHidden(true)
                    
            }
            
        }
        .historyChartAxes(days: days, selectedIndex: selectedIndex, goalLabel: goals.first?.value, top: top, onTouch: onTouch)
        .frame(height: height)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { chartWidth = $0 }
        
    }
    
}

fileprivate struct Styles {
    
    static let barWidth = AppToken.Size.chartBar
    static let shineOffset = AppToken.Border.thin
    static let track = AppColor.Field.track
    static let bar = AppColor.Activity.graphic
    static let shine = AppColor.Glass.shine
    // Réglage du graphique (calcul, pas du design) : part de la colonne occupée par une barre sur un mois
    static let monthRatio = 0.6
    
}

#Preview {
    
    let days = zip(["L", "M", "M", "J", "V", "S", "D"], [30, 60, 0, 45, 0, 0, 0]).enumerated().map { HistoryChartDay(id: $0.offset, label: $0.element.0, isFuture: $0.offset > 3, kcal: 0, minutes: $0.element.1, burnedTotal: 0, accessibilityLabel: "") }
    
    HistoryBarChart(days: days, goals: [GoalStep(start: 0, end: 6, value: 26)], selectedIndex: 3, tooltip: "45 min") { _ in }
        .padding()
        .background(AppColor.Background.surface)
        
}
