// Bulle d'un graphique (composant ChartTooltip) : valeur du jour touché, en verre, au-dessus du point ou de la barre.

import SwiftUI

struct ChartTooltip: View {
    
    let value: String
    
    var body: some View {
        
        Text(value)
            .zakfitFont(Styles.font)
            .foregroundStyle(Styles.text)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, Styles.horizontalPadding)
            .padding(.vertical, Styles.verticalPadding)
            .background {
                
                // Verre : flou, voile, reflet d'1 pt en haut, contour fin
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(Capsule().fill(Styles.fill.shadow(.inner(color: Styles.shine, radius: 0, x: 0, y: Styles.shineOffset))))
                    .overlay(Capsule().stroke(Styles.stroke, lineWidth: Styles.strokeWidth))
                    
            }
            
    }
    
}

fileprivate struct Styles {
    
    static let horizontalPadding = AppToken.Spacing.xs
    static let verticalPadding = AppToken.Spacing.xs3
    static let strokeWidth = AppToken.Border.thin
    static let shineOffset = AppToken.Border.thin
    static let font = AppFont.Text.axis
    static let text = AppColor.Selection.chipOnText
    static let fill = AppColor.Selection.chipOnFill
    static let stroke = AppColor.Selection.chipOnStroke
    static let shine = AppColor.Glass.shine
    
}

#Preview {
    
    ChartTooltip(value: "1060 kcal")
        .padding()
        .background(AppColor.Background.surface)
        
}
