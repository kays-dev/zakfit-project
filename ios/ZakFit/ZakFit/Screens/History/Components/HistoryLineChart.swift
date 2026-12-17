// Courbe d'un graphique de l'Historique (CalorieLineChart, BurnedCaloriesChart, par jour ou par heure) : aire en dégradé jusqu'à maintenant, objectif en escalier pointillé, point touché (repère, point, bulle).

import Charts
import SwiftUI

struct HistoryLineChart: View {
    
    let points: [HistoryChartPoint]
    // Valeur d'un point : kcal consommées, ou cumul des kcal brûlées
    let value: (HistoryChartPoint) -> Double
    let goals: [GoalStep]
    let color: Color
    let selectedIndex: Int?
    let tooltip: String?
    // VoiceOver : titre du graphique, jour touché et sa valeur
    let accessibilityLabel: String
    let accessibilityValue: String
    var accessibilityHint = "Balaie vers le haut ou le bas pour choisir un jour"
    let onTouch: (Int) -> Void
    let onAdjust: (Bool) -> Void
    
    @ScaledMetric(relativeTo: .caption) private var height = AppToken.Size.historyChart
    @ScaledMetric(relativeTo: .caption) private var pointSize = AppToken.Size.chartPoint
    
    var body: some View {
        
        // Jusqu'à maintenant : la courbe s'arrête au dernier point passé
        let past = points.filter { !$0.isFuture }
        let top = HistoryChartScale.top(values: past.map(value), goals: goals.map(\.value))
        
        Chart {
            
            ForEach(past) { day in
                
                AreaMark(x: .value("Jour", day.id), y: .value("Valeur", value(day)))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(LinearGradient(colors: [color.opacity(Styles.areaOpacity), color.opacity(0)], startPoint: .top, endPoint: .bottom))
                    
                LineMark(x: .value("Jour", day.id), y: .value("Valeur", value(day)))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(color)
                    .lineStyle(StrokeStyle(lineWidth: Styles.lineWidth, lineCap: .round))
                    
            }
            
            // Un seul jour passé : un point, la courbe ne peut pas se tracer
            if past.count == 1, let day = past.first, day.id != selectedIndex {
                
                PointMark(x: .value("Jour", day.id), y: .value("Valeur", value(day)))
                    .foregroundStyle(color)
                    
            }
            
            RuleMark(y: .value("Valeur", 0))
                .foregroundStyle(Styles.baseline)
                .lineStyle(StrokeStyle(lineWidth: Styles.baselineWidth))
                
            GoalStepMarks(steps: goals)
            
            if let selectedIndex, let day = past.first(where: { $0.id == selectedIndex }) {
                
                RuleMark(x: .value("Jour", day.id), yStart: .value("Valeur", 0), yEnd: .value("Valeur", value(day)))
                    .foregroundStyle(Styles.markerColor)
                    .lineStyle(StrokeStyle(lineWidth: Styles.markerWidth))
                    
                PointMark(x: .value("Jour", day.id), y: .value("Valeur", value(day)))
                    .symbol {
                        
                        // Point de mesure (ChartPoint) : halo, point plein cerclé
                        Circle()
                            .fill(color.opacity(AppToken.Opacity.halo))
                            .overlay {
                                
                                Circle()
                                    .fill(color)
                                    .overlay(Circle().stroke(Styles.pointStroke, lineWidth: Styles.pointStrokeWidth))
                                    .frame(width: pointSize * Styles.coreRatio, height: pointSize * Styles.coreRatio)
                                    
                            }
                            .frame(width: pointSize, height: pointSize)
                            
                    }
                    
            }
            
        }
        .historyChartAxes(points: points, selectedIndex: selectedIndex, axisValues: goals.first.map { [$0.value] } ?? [], top: top, tooltip: tooltip, tooltipValue: past.first { $0.id == selectedIndex }.map(value), accessibilityLabel: accessibilityLabel, accessibilityValue: accessibilityValue, accessibilityHint: accessibilityHint, onTouch: onTouch, onAdjust: onAdjust)
        .frame(height: height)
        
    }
    
}

fileprivate struct Styles {
    
    static let lineWidth = AppToken.Border.chartLine
    static let areaOpacity = AppToken.Opacity.halo
    static let baseline = AppColor.Border.divider
    static let baselineWidth = AppToken.Border.thin
    static let markerColor = AppColor.Text.tertiary
    static let markerWidth = AppToken.Border.thin
    static let pointStroke = AppColor.Glass.stroke
    static let pointStrokeWidth = AppToken.Border.goalLine
    // Réglage du point (calcul, pas du design) : le point plein fait la moitié du halo (7 pt sur 14, maquette)
    static let coreRatio = 0.5
    
}

#Preview {
    
    let points = zip(["L", "M", "M", "J", "V", "S", "D"], [1880.0, 1950, 1700, 1060, 0, 0, 0]).enumerated().map { HistoryChartPoint(id: $0.offset, label: $0.element.0, isFuture: $0.offset > 3, kcal: $0.element.1, minutes: 0, burnedTotal: 0, calorieGoal: 1920, minutesGoal: 26, accessibilityLabel: "") }
    
    HistoryLineChart(points: points, value: \.kcal, goals: [GoalStep(start: 0, end: 6, value: 1920)], color: AppColor.Food.graphic, selectedIndex: 3, tooltip: "1060 kcal", accessibilityLabel: "Calories consommées", accessibilityValue: "", onTouch: { _ in }, onAdjust: { _ in })
        .padding()
        .background(AppColor.Background.surface)
        
}
