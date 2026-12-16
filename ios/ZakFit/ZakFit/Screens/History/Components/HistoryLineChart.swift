// Courbe d'un graphique par jour (CalorieLineChart, BurnedCaloriesChart) : aire en dégradé jusqu'à aujourd'hui, objectif en escalier pointillé, jour touché (repère, point, bulle).

import Charts
import SwiftUI

struct HistoryLineChart: View {
    
    let days: [HistoryChartDay]
    // Valeur d'un jour : kcal consommées, ou cumul des kcal brûlées
    let value: (HistoryChartDay) -> Double
    let goals: [GoalStep]
    let color: Color
    // Unité lue par VoiceOver (« kcal »)
    let unit: String
    let selectedIndex: Int?
    let tooltip: String?
    let onTouch: (Int) -> Void
    
    @ScaledMetric(relativeTo: .caption) private var height = AppToken.Size.historyChart
    @ScaledMetric(relativeTo: .caption) private var pointSize = AppToken.Size.chartPoint
    
    var body: some View {
        
        // Jusqu'à aujourd'hui : la courbe s'arrête au dernier jour passé
        let past = days.filter { !$0.isFuture }
        let top = HistoryChartStyles.top(values: past.map(value), goals: goals.map(\.value))
        
        Chart {
            
            ForEach(past) { day in
                
                AreaMark(x: .value("Jour", day.id), y: .value(unit, value(day)))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(LinearGradient(colors: [color.opacity(Styles.areaOpacity), color.opacity(0)], startPoint: .top, endPoint: .bottom))
                    
                LineMark(x: .value("Jour", day.id), y: .value(unit, value(day)))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(color)
                    .lineStyle(StrokeStyle(lineWidth: Styles.lineWidth, lineCap: .round))
                    .accessibilityLabel(day.accessibilityLabel)
                    .accessibilityValue("\(Int(value(day).rounded())) \(unit)")
                    
            }
            
            RuleMark(y: .value(unit, 0))
                .foregroundStyle(HistoryChartStyles.baseline)
                .lineStyle(StrokeStyle(lineWidth: HistoryChartStyles.baselineWidth))
                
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
            
            if let selectedIndex, let day = past.first(where: { $0.id == selectedIndex }) {
                
                RuleMark(x: .value("Jour", day.id))
                    .foregroundStyle(HistoryChartStyles.markerColor)
                    .lineStyle(StrokeStyle(lineWidth: HistoryChartStyles.markerWidth))
                    .annotation(position: .top, spacing: HistoryChartStyles.annotationSpacing, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        
                        if let tooltip { ChartTooltip(value: tooltip) }
                        
                    }
                    .accessibilityHidden(true)
                    
                PointMark(x: .value("Jour", day.id), y: .value(unit, value(day)))
                    .symbol {
                        
                        // Point de mesure (ChartPoint) : halo, point plein cerclé
                        Circle()
                            .fill(color.opacity(AppToken.Opacity.halo))
                            .overlay {
                                
                                Circle()
                                    .fill(color)
                                    .overlay(Circle().stroke(Styles.pointStroke, lineWidth: Styles.pointStrokeWidth))
                                    .padding(pointSize / 4)
                                    
                            }
                            .frame(width: pointSize, height: pointSize)
                            
                    }
                    .accessibilityHidden(true)
                    
            }
            
        }
        .historyChartAxes(days: days, selectedIndex: selectedIndex, goalLabel: goals.first?.value, top: top, onTouch: onTouch)
        .frame(height: height)
        
    }
    
}

fileprivate struct Styles {
    
    static let lineWidth = AppToken.Border.chartLine
    static let areaOpacity = AppToken.Opacity.halo
    static let pointStroke = AppColor.Background.surface
    static let pointStrokeWidth = AppToken.Border.goalLine
    
}

#Preview {
    
    let days = zip(["L", "M", "M", "J", "V", "S", "D"], [1880.0, 1950, 1700, 1060, 0, 0, 0]).enumerated().map { HistoryChartDay(id: $0.offset, label: $0.element.0, isFuture: $0.offset > 3, kcal: $0.element.1, minutes: 0, burnedTotal: 0, accessibilityLabel: "") }
    
    HistoryLineChart(days: days, value: \.kcal, goals: [GoalStep(start: 0, end: 6, value: 1920)], color: AppColor.Food.graphic, unit: "kcal", selectedIndex: 3, tooltip: "1060 kcal") { _ in }
        .padding()
        .background(AppColor.Background.surface)
        
}
