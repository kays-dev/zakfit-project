// Barres d'un graphique de l'Historique (ActivityBarChart, minutes par heure, calories par repas) : capsule de couleur sur sa piste grise, objectif en escalier pointillé ; point touché en plein, les autres en transparence, bulle de sa valeur.

import Charts
import SwiftUI

struct HistoryBarChart: View {
    
    let points: [HistoryChartPoint]
    // Valeur d'un point : minutes d'un jour ou d'une heure, kcal d'un repas
    let value: (HistoryChartPoint) -> Double
    var color: Color = AppColor.Activity.graphic
    var goals: [GoalStep] = []
    // Échelle écrite à gauche (0, 15, 30, 45, 60) : sa plus grande valeur fixe le haut des barres ; vide : la valeur de l'objectif
    var scale: [Int] = []
    let selectedIndex: Int?
    let tooltip: String?
    // Valeur grisée au-dessus de chaque barre, à la place des bulles (calories par repas)
    var valueLabel: ((HistoryChartPoint) -> String?)? = nil
    // VoiceOver : titre du graphique, point touché et sa valeur
    let accessibilityLabel: String
    let accessibilityValue: String
    var accessibilityHint = "Balaie vers le haut ou le bas pour choisir un jour"
    let onTouch: (Int) -> Void
    let onAdjust: (Bool) -> Void
    
    @ScaledMetric(relativeTo: .caption) private var height = AppToken.Size.historyChart
    // Largeur du graphique : au-delà de 7 points, la barre prend une part de sa colonne
    @State private var chartWidth: CGFloat = 0
    
    var body: some View {
        
        // Avec une échelle : sa plus grande valeur, plus la place de la bulle
        let top = scale.max().map { Double($0) * HistoryChartScale.headroom } ?? HistoryChartScale.top(values: points.map(value), goals: goals.map(\.value))
        // Haut des pistes et des barres : la plus grande valeur de l'échelle, sinon le haut du graphique
        let barTop = scale.max().map(Double.init) ?? top
        // Jusqu'à 7 points : barres de 30 pt (maquette) ; au-delà : la largeur suit le nombre de points
        let width: MarkDimension = .fixed(points.count > 7 ? max(chartWidth / CGFloat(points.count) * Styles.columnRatio, Styles.minimumWidth) : Styles.barWidth)
        
        Chart {
            
            ForEach(points) { point in
                
                // Piste de toute la hauteur
                BarMark(x: .value("Point", point.id), yStart: .value("Valeur", 0), yEnd: .value("Valeur", barTop), width: width)
                    .foregroundStyle(Styles.track)
                    .clipShape(Capsule())
                    
                // Rien après maintenant (séance en cours qui déborde sur une heure à venir)
                if value(point) > 0, !point.isFuture {
                    
                    BarMark(x: .value("Point", point.id), yStart: .value("Valeur", 0), yEnd: .value("Valeur", min(value(point), barTop)), width: width)
                        .foregroundStyle(color.shadow(.inner(color: Styles.shine, radius: 0, x: 0, y: Styles.shineOffset)))
                        .opacity(selectedIndex == nil || selectedIndex == point.id ? 1 : AppToken.Opacity.dimmed)
                        .clipShape(Capsule())
                        
                }
                
            }
            
            GoalStepMarks(steps: goals)
            
        }
        .historyChartAxes(points: points, selectedIndex: selectedIndex, axisValues: scale.isEmpty ? goals.first.map { [$0.value] } ?? [] : scale, top: top, tooltip: tooltip, tooltipValue: points.first { $0.id == selectedIndex }.map { min(value($0), barTop) }, valueLabel: valueLabel, accessibilityLabel: accessibilityLabel, accessibilityValue: accessibilityValue, accessibilityHint: accessibilityHint, onTouch: onTouch, onAdjust: onAdjust)
        .frame(height: height)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { chartWidth = $0 }
        
    }
    
}

fileprivate struct Styles {
    
    static let barWidth = AppToken.Size.chartBar
    static let minimumWidth = AppToken.Border.thin
    static let shineOffset = AppToken.Border.thin
    static let track = AppColor.Field.track
    static let shine = AppColor.Glass.shine
    // Réglage du graphique (calcul, pas du design) : part de la colonne occupée par une barre sur un mois ou sur 24 heures
    static let columnRatio = 0.6
    
}

#Preview {
    
    let points = zip(["L", "M", "M", "J", "V", "S", "D"], [30, 60, 0, 45, 0, 0, 0]).enumerated().map { HistoryChartPoint(id: $0.offset, label: $0.element.0, isFuture: $0.offset > 3, kcal: 0, minutes: $0.element.1, burnedTotal: 0, calorieGoal: 1920, minutesGoal: 26, accessibilityLabel: "") }
    
    HistoryBarChart(points: points, value: { Double($0.minutes) }, goals: [GoalStep(start: 0, end: 6, value: 26)], selectedIndex: 3, tooltip: "45 min", accessibilityLabel: "Minutes d'activité", accessibilityValue: "", onTouch: { _ in }, onAdjust: { _ in })
        .padding()
        .background(AppColor.Background.surface)
        
}
