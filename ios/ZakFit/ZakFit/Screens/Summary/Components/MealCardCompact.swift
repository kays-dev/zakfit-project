// Repas en version courte du Résumé (composant MealCardCompact) : pastille et type, total en kcal ou « — » s'il est vide, une ligne par aliment (nom, kcal).
// Toucher un aliment ouvre sa fiche en modification, comme dans l'écran Repas (F35) ; pas d'ajout ici.

import SwiftUI

struct MealCardCompact: View {
    
    let mealType: MealType
    // nil : repas vide
    let kcal: String?
    var items: [MealItemResponse] = []
    var onOpen: (MealItemResponse) -> Void = { _ in }
    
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
            
            ForEach(items) { item in
                
                Button { onOpen(item) } label: {
                    
                    HStack {
                        
                        Text(item.foodName)
                            .zakfitFont(Styles.nameFont)
                            .foregroundStyle(Styles.primaryColor)
                            .multilineTextAlignment(.leading)
                            
                        Spacer(minLength: Styles.spacing)
                        
                        HStack(alignment: .firstTextBaseline, spacing: Styles.valueSpacing) {
                            
                            Text("\(Int(item.nutrients.kcal.rounded()))")
                                .zakfitFont(Styles.valueFont)
                                
                            Text("kcal")
                                .zakfitFont(Styles.unitFont)
                                
                        }
                        .foregroundStyle(Styles.primaryColor)
                        
                    }
                    .padding(.vertical, Styles.itemPadding)
                    .contentShape(Rectangle())
                    
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityHint("Ouvre la fiche pour modifier la quantité ou le repas")
                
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
    static let itemPadding = AppToken.Spacing.xs
    static let horizontalPadding = AppToken.Spacing.xl2
    static let verticalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    static let background = AppColor.Background.surface
    static let titleFont = AppFont.Title.title2
    static let nameFont = AppFont.Text.body
    static let valueFont = AppFont.Number.numberM
    static let unitFont = AppFont.Text.footnote
    static let missingFont = AppFont.Text.body
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    
}

#Preview {
    
    VStack(spacing: AppToken.Spacing.l) {
        
        MealCardCompact(mealType: .breakfast, kcal: "420", items: PreviewMealService.meals[0].items)
        MealCardCompact(mealType: .dinner, kcal: nil)
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
