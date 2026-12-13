// Résumé du jour (composant DaySummaryCard) : kcal consommées (vert), anneau du restant (orange), kcal brûlées (violet), puis les 3 macros.

import SwiftUI

struct DaySummaryCard: View {
    
    let consumed: String
    let burned: String
    let remaining: String
    let ringCaption: String
    let ringProgress: Double
    let macros: [DayMacro]
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            HStack(spacing: Styles.rowSpacing) {
                
                figure(consumed, caption: "consommées", color: Styles.consumedColor)
                
                ProgressRing(progress: ringProgress, value: remaining, unit: ringCaption, color: Styles.ringColor, size: .large)
                
                figure(burned, caption: "brûlées", color: Styles.burnedColor)
                
            }
            .frame(maxWidth: .infinity)
            
            HStack(alignment: .top, spacing: Styles.rowSpacing) {
                
                ForEach(macros) { macro in
                    
                    MacroBar(title: macro.title, progress: macro.progress, value: macro.text)
                    
                }
                
            }
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .background(Styles.background, in: RoundedRectangle(cornerRadius: Styles.radius))
        
    }
    
    // Chiffre et sa légende de part et d'autre de l'anneau
    private func figure(_ value: String, caption: String, color: Color) -> some View {
        
        VStack(spacing: Styles.figureSpacing) {
            
            Text(value)
                .zakfitFont(Styles.figureFont)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(Styles.minimumScale)
            
            Text(caption)
                .zakfitFont(Styles.captionFont)
                .foregroundStyle(Styles.captionColor)
            
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xl2
    static let rowSpacing = AppToken.Spacing.l
    static let figureSpacing = AppToken.Spacing.xs3
    static let horizontalPadding = AppToken.Spacing.xl3
    static let verticalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    static let background = AppColor.Background.surface
    static let figureFont = AppFont.Number.ringM
    static let captionFont = AppFont.Text.caption2
    static let captionColor = AppColor.Text.secondary
    static let consumedColor = AppColor.Food.text
    static let burnedColor = AppColor.Activity.text
    static let ringColor = AppColor.Accent.graphic
    static let minimumScale = 0.7
    
}

#Preview {
    
    DaySummaryCard(consumed: "1060", burned: "410", remaining: "1270", ringCaption: "kcal restantes\nsur 1920", ringProgress: 0.55, macros: [
        .init(title: "Protéines", grams: 56, goal: 130),
        .init(title: "Glucides", grams: 139, goal: 200),
        .init(title: "Lipides", grams: 18, goal: nil)
    ])
    .padding()
    .background(AppColor.Background.base)
    
}
