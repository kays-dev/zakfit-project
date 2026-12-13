// Tube d'une macro (composant MacroBar) : nom, tube vert rempli selon la part de la cible, valeur « 56 / 130 g ».

import SwiftUI

struct MacroBar: View {
    
    let title: String
    // Part remplie, de 0 à 1 (0 sans cible)
    let progress: Double
    let value: String
    
    @ScaledMetric(relativeTo: .footnote) private var height = AppToken.Size.macroBar
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            Text(title)
                .zakfitFont(Styles.titleFont)
                .foregroundStyle(Styles.textColor)
            
            Capsule()
                .fill(Styles.track)
                .frame(height: height)
                .overlay(alignment: .leading) {
                    
                    GeometryReader { proxy in
                        
                        Capsule()
                            .fill(Styles.fill.shadow(.inner(color: Styles.shine, radius: 0, x: 0, y: Styles.shineOffset)))
                            .frame(width: proxy.size.width * min(max(progress, 0), 1))
                        
                    }
                    
                }
                .clipShape(Capsule())
                .animation(.easeOut(duration: Styles.animationDuration), value: progress)
            
            Text(value)
                .zakfitFont(Styles.valueFont)
                .foregroundStyle(Styles.textColor)
                .lineLimit(1)
                .minimumScaleFactor(Styles.minimumScale)
            
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) : \(value)")
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs3
    static let titleFont = AppFont.Text.footnote
    static let valueFont = AppFont.Text.subhead
    static let textColor = AppColor.Text.secondary
    static let track = AppColor.Field.track
    static let fill = AppColor.Food.graphic
    static let shine = AppColor.Glass.shine
    static let shineOffset = AppToken.Border.thin
    static let minimumScale = 0.8
    static let animationDuration = AppToken.Animation.base
    
}

#Preview {
    
    HStack(spacing: AppToken.Spacing.l) {
        
        MacroBar(title: "Protéines", progress: 0.43, value: "56 / 130 g")
        MacroBar(title: "Glucides", progress: 0.7, value: "139 / 200 g")
        MacroBar(title: "Lipides", progress: 0, value: "18 g")
        
    }
    .padding()
    .background(AppColor.Background.surface)
    
}
