// Carte d'un repas du journal (composant MealCard) : pastille et titre, total en kcal, une ligne par aliment, séparateur, « + Ajouter un aliment ».

import SwiftUI

struct MealCard: View {
    
    let meal: MealResponse
    // nil : pas d'ajout (un autre jour qu'aujourd'hui)
    let onAdd: (() -> Void)?
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            HStack {
                
                HStack(spacing: Styles.spacing) {
                    
                    IconChip(icon: meal.mealType.icon)
                    
                    Text(meal.mealType.name)
                        .zakfitFont(Styles.titleFont)
                        .foregroundStyle(Styles.primaryColor)
                        .accessibilityAddTraits(.isHeader)
                    
                }
                
                Spacer()
                
                kcal(meal.total.kcal, color: Styles.secondaryColor)
                
            }
            
            ForEach(meal.items) { item in
                
                HStack {
                    
                    VStack(alignment: .leading, spacing: Styles.lineSpacing) {
                        
                        Text(item.foodName)
                            .zakfitFont(Styles.nameFont)
                            .foregroundStyle(Styles.primaryColor)
                        
                        Text(item.portionText)
                            .zakfitFont(Styles.portionFont)
                            .foregroundStyle(Styles.secondaryColor)
                        
                    }
                    
                    Spacer(minLength: Styles.spacing)
                    
                    kcal(item.nutrients.kcal, color: Styles.primaryColor)
                    
                }
                .padding(.vertical, Styles.itemPadding)
                .accessibilityElement(children: .combine)
                
            }
            
            if let onAdd {
                
                Rectangle()
                    .fill(Styles.divider)
                    .frame(height: Styles.dividerHeight)
                
                InlineButton(title: "Ajouter un aliment", icon: .plus, action: onAdd)
                    .accessibilityLabel("Ajouter un aliment \(meal.mealType.destination)")
                
            }
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Styles.background, in: RoundedRectangle(cornerRadius: Styles.radius))
        
    }
    
    // « 420 kcal » : chiffre Doto, unité SF Pro
    private func kcal(_ value: Double, color: Color) -> some View {
        
        HStack(alignment: .firstTextBaseline, spacing: Styles.lineSpacing) {
            
            Text("\(Int(value.rounded()))")
                .zakfitFont(Styles.numberFont)
            
            Text("kcal")
                .zakfitFont(Styles.unitFont)
            
        }
        .foregroundStyle(color)
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let lineSpacing = AppToken.Spacing.xs3
    static let itemPadding = AppToken.Spacing.xs
    static let horizontalPadding = AppToken.Spacing.xl3
    static let verticalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    static let dividerHeight = AppToken.Border.thin
    static let background = AppColor.Background.surface
    static let divider = AppColor.Border.divider
    static let titleFont = AppFont.Title.title2
    static let nameFont = AppFont.Text.body
    static let portionFont = AppFont.Text.caption
    static let numberFont = AppFont.Number.numberM
    static let unitFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    
}

#Preview {
    
    MealCard(meal: PreviewMealService.meals[0]) { }
        .padding()
        .background(AppColor.Background.base)
    
}
