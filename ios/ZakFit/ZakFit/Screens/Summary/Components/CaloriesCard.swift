// Carte « Aujourd'hui » du Résumé (composant CaloriesCard) : kcal restantes en grand, kcal brûlées en violet, anneau orange de l'objectif atteint (consommé moins brûlé), la part en trop en rouge ; sans objectif, un lien vers Objectifs.

import SwiftUI

struct CaloriesCard: View {
    
    let remaining: String
    let caption: String
    let burned: String
    let ringProgress: Double
    let ringValue: String
    // nil : un objectif existe ; sinon « Définir un objectif » ouvre Objectifs
    var onSetGoal: (() -> Void)?
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            SummaryCardHeader(icon: .flame, title: "Aujourd'hui")
            
            HStack(spacing: Styles.spacing) {
                
                VStack(alignment: .leading, spacing: Styles.figureSpacing) {
                    
                    Text(remaining)
                        // Le tiret en police du texte : en Doto il se lit « -- »
                        .zakfitFont(remaining == "—" ? Styles.missingFont : Styles.figureFont)
                        .foregroundStyle(Styles.primaryColor)
                        .lineLimit(1)
                        .minimumScaleFactor(Styles.minimumScale)
                    
                    Text(caption)
                        .zakfitFont(Styles.captionFont)
                        .foregroundStyle(Styles.secondaryColor)
                    
                    HStack(spacing: Styles.burnedSpacing) {
                        
                        AppImage.Icon.flame.image
                            .resizable()
                            .scaledToFit()
                            .frame(width: Styles.iconSize, height: Styles.iconSize)
                            .accessibilityHidden(true)
                        
                        Text(burned)
                            .zakfitFont(Styles.captionFont)
                        
                    }
                    .foregroundStyle(Styles.burnedColor)
                    .padding(.top, Styles.burnedTopPadding)
                    
                }
                .accessibilityElement(children: .combine)
                
                Spacer(minLength: Styles.spacing)
                
                ProgressRing(progress: ringProgress, value: ringValue, unit: "", color: Styles.ringColor, overflowColor: Styles.overflowColor)
                    .accessibilityLabel(onSetGoal == nil ? "\(ringValue) de l'objectif atteint" : "pas d'objectif")
                
            }
            
            if let onSetGoal {
                
                InlineButton(title: "Définir un objectif", icon: .target, style: .secondary, action: onSetGoal)
                
            }
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Styles.background, in: RoundedRectangle(cornerRadius: Styles.radius))
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let figureSpacing = AppToken.Spacing.xs3
    static let burnedSpacing = AppToken.Spacing.xs
    static let burnedTopPadding = AppToken.Spacing.xs
    static let horizontalPadding = AppToken.Spacing.xl2
    static let verticalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    static let iconSize = AppToken.Size.iconMini
    static let minimumScale = 0.6
    static let background = AppColor.Background.surface
    static let figureFont = AppFont.Number.numberXL
    static let missingFont = AppFont.Title.largeTitle
    static let captionFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let burnedColor = AppColor.Activity.text
    static let ringColor = AppColor.Accent.graphic
    // Objectif dépassé : rouge des états de danger
    static let overflowColor = AppColor.Status.dangerBase
    
}

#Preview {
    
    VStack(spacing: AppToken.Spacing.l) {
        
        CaloriesCard(remaining: "1270", caption: "kcal restantes", burned: "410 kcal brûlées", ringProgress: 0.34, ringValue: "34%")
        CaloriesCard(remaining: "192", caption: "kcal en trop", burned: "0 kcal brûlées", ringProgress: 1.1, ringValue: "110%")
        CaloriesCard(remaining: "—", caption: "pas d'objectif ce jour-là", burned: "0 kcal brûlées", ringProgress: 0, ringValue: "—") { }
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
