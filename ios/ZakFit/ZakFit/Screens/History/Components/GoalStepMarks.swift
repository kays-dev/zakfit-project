// Ligne d'objectif en escalier d'un graphique par jour : une marche pointillée par valeur ; à partir de la 2e marche, sa valeur au début de la marche (la 1re est à gauche, sur l'axe).

import Charts
import SwiftUI

struct GoalStepMarks: ChartContent {
    
    let steps: [GoalStep]
    
    var body: some ChartContent {
        
        ForEach(steps) { step in
            
            RuleMark(xStart: .value("Jour", Double(step.start) - 0.5), xEnd: .value("Jour", Double(step.end) + 0.5), y: .value("Objectif", step.value))
                .foregroundStyle(Styles.color)
                .lineStyle(StrokeStyle(lineWidth: Styles.lineWidth, dash: Styles.dash))
                .annotation(position: .top, alignment: .leading, spacing: Styles.spacing) {
                    
                    if step.id != steps.first?.id {
                        
                        Text("\(step.value)")
                            .zakfitFont(Styles.font)
                            .foregroundStyle(Styles.color)
                            
                    }
                    
                }
                // Lu avec la valeur de chaque jour
                .accessibilityHidden(true)
                
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs3
    // Pointillés 4 / 4 de 1,5 pt (maquette)
    static let lineWidth = AppToken.Border.goalLine
    static let dash = [AppToken.Scale.primitive4, AppToken.Scale.primitive4]
    static let font = AppFont.Text.axis
    static let color = AppColor.Text.tertiary
    
}
