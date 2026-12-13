// Aliment choisi, dans le cadre en pointillés (composant FoodResult, état choisi) : emoji, nom, kcal et portion, étiquette du repas.

import SwiftUI

struct SelectedFoodRow: View {
    
    let food: SelectedFood
    
    @ScaledMetric(relativeTo: .body) private var emojiSize = AppToken.Size.emojiTile
    
    var body: some View {
        
        HStack(spacing: Styles.spacing) {
            
            Text(food.food.emoji)
                .zakfitFont(Styles.emojiFont)
                .frame(width: emojiSize, height: emojiSize)
                .background(Styles.emojiFill, in: RoundedRectangle(cornerRadius: Styles.emojiRadius))
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: Styles.textSpacing) {
                
                Text(food.food.name)
                    .zakfitFont(Styles.nameFont)
                    .foregroundStyle(Styles.nameColor)
                
                Text(food.detailText)
                    .zakfitFont(Styles.detailFont)
                    .foregroundStyle(Styles.detailColor)
                
            }
            
            Spacer(minLength: Styles.textSpacing)
            
            Badge(title: food.mealType.title, icon: food.mealType.icon)
            
        }
        .padding(.vertical, Styles.verticalPadding)
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let textSpacing = AppToken.Spacing.xs3
    static let verticalPadding = AppToken.Spacing.s
    // Même fond que les ronds de FoodRow (la modale est sur le fond « raised »)
    static let emojiFill = AppColor.Field.fill
    static let emojiRadius = AppToken.Radius.m
    static let emojiFont = AppFont.Text.headline
    static let nameFont = AppFont.Text.body
    static let nameColor = AppColor.Text.primary
    static let detailFont = AppFont.Text.caption
    static let detailColor = AppColor.Text.secondary
    
}

#Preview {
    
    let egg = PreviewFoodService.foods[1]
    
    SelectedFoodRow(food: SelectedFood(food: egg, measure: egg.measures[1], quantity: 2, mealType: .lunch))
        .padding()
        .background(AppColor.Background.surface)
    
}
