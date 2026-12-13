// Informations nutritionnelles de la fiche (composant NutritionFacts) : protéines, glucides, lipides avec leur icône, l'énergie dans un anneau, puis la portion.

import SwiftUI

struct NutritionFacts: View {
    
    let nutrients: Nutrients
    let ringProgress: Double
    let kcalText: String
    // Ligne de la portion sous les valeurs (fiche) ; absente dans Créer un aliment
    var portionLine: String?
    
    @ScaledMetric(relativeTo: .caption) private var iconSize = AppToken.Size.iconMini
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            HStack(spacing: Styles.rowSpacing) {
                
                VStack(spacing: Styles.spacing) {
                    
                    macro(icon: .drumstick, title: "Protéines", grams: nutrients.protein)
                    macro(icon: .wheat, title: "Glucides", grams: nutrients.carbs)
                    macro(icon: .droplet, title: "Lipides", grams: nutrients.fat)
                    
                }
                
                ProgressRing(progress: ringProgress, value: kcalText, unit: "kcal")
                
            }
            
            if let portionLine {
                
                Text(portionLine)
                    .zakfitFont(Styles.captionFont)
                    .foregroundStyle(Styles.secondaryColor)
                
            }
            
        }
        
    }
    
    // Une ligne : icône verte et libellé à gauche, grammes à droite
    private func macro(icon: AppImage.Icon, title: String, grams: Double) -> some View {
        
        HStack(spacing: Styles.labelSpacing) {
            
            icon.image
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .foregroundStyle(Styles.iconColor)
                .accessibilityHidden(true)
            
            Text(title)
                .zakfitFont(Styles.captionFont)
                .foregroundStyle(Styles.secondaryColor)
            
            Spacer()
            
            Text("\(Int(grams.rounded())) g")
                .zakfitFont(Styles.valueFont)
                .foregroundStyle(Styles.valueColor)
            
        }
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let rowSpacing = AppToken.Spacing.xl5
    static let labelSpacing = AppToken.Spacing.xs3
    static let iconColor = AppColor.Food.text
    static let captionFont = AppFont.Text.caption
    static let secondaryColor = AppColor.Text.secondary
    static let valueFont = AppFont.Text.headline
    static let valueColor = AppColor.Text.primary
    
}

#Preview {
    
    NutritionFacts(nutrients: Nutrients(kcal: 161, protein: 15, carbs: 1, fat: 11), ringProgress: 0.7, kcalText: "161", portionLine: "Pour 2 pièces (120 g) · 134 kcal pour 100 g")
        .padding()
        .background(AppColor.Background.surface)
    
}
