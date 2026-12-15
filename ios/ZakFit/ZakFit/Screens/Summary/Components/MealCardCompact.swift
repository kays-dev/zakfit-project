// Repas en version courte du Résumé (composant MealCardCompact) : pastille et type, total en kcal ou « — » s'il est vide, « + Ajouter un aliment ».

import SwiftUI

struct MealCardCompact: View {
    
    let mealType: MealType
    // nil : repas vide
    let kcal: String?
    // nil : jour passé, l'ajout se fait seulement aujourd'hui
    let onAdd: (() -> Void)?
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            HStack(spacing: Styles.spacing) {
                
                IconChip(icon: mealType.icon)
                
                Text(mealType.name)
                    .zakfitFont(Styles.titleFont)
                    .foregroundStyle(Styles.primaryColor)
                    .lineLimit(1)
                
                Spacer(minLength: Styles.valueSpacing)
                
                HStack(alignment: .firstTextBaseline, spacing: Styles.valueSpacing) {
                    
                    if let kcal {
                        
                        Text(kcal)
                            .zakfitFont(Styles.valueFont)
                        
                        Text("kcal")
                            .zakfitFont(Styles.unitFont)
                        
                    } else {
                        
                        // Le tiret en police du texte : en Doto il se lit « -- »
                        Text("—")
                            .zakfitFont(Styles.missingFont)
                        
                    }
                    
                }
                .foregroundStyle(Styles.secondaryColor)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(kcal.map { "\($0) kcal" } ?? "vide")
                
            }
            .accessibilityElement(children: .combine)
            
            if let onAdd {
                
                InlineButton(title: "Ajouter un aliment", icon: .plus, action: onAdd)
                    .accessibilityLabel("Ajouter un aliment au \(mealType.name.lowercased())")
                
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
    static let valueSpacing = AppToken.Spacing.xs3
    static let horizontalPadding = AppToken.Spacing.xl2
    static let verticalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    static let background = AppColor.Background.surface
    static let titleFont = AppFont.Title.title2
    static let valueFont = AppFont.Number.numberM
    static let unitFont = AppFont.Text.footnote
    static let missingFont = AppFont.Text.body
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    
}

#Preview {
    
    VStack(spacing: AppToken.Spacing.l) {
        
        MealCardCompact(mealType: .breakfast, kcal: "420") { }
        MealCardCompact(mealType: .dinner, kcal: nil) { }
        MealCardCompact(mealType: .snack, kcal: nil, onAdd: nil)
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
