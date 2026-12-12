// Ligne d'aliment (composant FoodResult) : emoji de la famille, nom, kcal d'une portion type, badge « À moi », « + » ; toucher la ligne ouvre la fiche.

import SwiftUI

struct FoodRow: View {
    
    let food: FoodResponse
    
    @ScaledMetric(relativeTo: .body) private var emojiSize = AppToken.Size.touchTarget
    @ScaledMetric(relativeTo: .body) private var iconSize = AppToken.Size.iconSmall
    
    var body: some View {
        
        HStack(spacing: Styles.spacing) {
            
            Text(food.emoji)
                .zakfitFont(Styles.emojiFont)
                .frame(width: emojiSize, height: emojiSize)
                .background(Styles.circleFill, in: Circle())
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: Styles.textSpacing) {
                
                Text(food.name)
                    .zakfitFont(Styles.nameFont)
                    .foregroundStyle(Styles.nameColor)
                    .multilineTextAlignment(.leading)
                
                Text(food.kcalText)
                    .zakfitFont(Styles.detailFont)
                    .foregroundStyle(Styles.detailColor)
                
            }
            
            Spacer()
            
            if food.isMine {
                
                Text("À moi")
                    .zakfitFont(Styles.badgeFont)
                    .foregroundStyle(Styles.detailColor)
                    .padding(.horizontal, Styles.badgePadding)
                    .padding(.vertical, Styles.textSpacing)
                    .background(Styles.circleFill, in: Capsule())
                
            }
            
            AppImage.Icon.plus.image
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .foregroundStyle(Styles.nameColor)
                .frame(width: emojiSize, height: emojiSize)
                .background(Styles.circleFill, in: Circle())
                .accessibilityHidden(true)
            
        }
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let textSpacing = AppToken.Spacing.xs3
    static let badgePadding = AppToken.Spacing.xs2
    static let circleFill = AppColor.Field.fill
    static let emojiFont = AppFont.Text.headline
    static let nameFont = AppFont.Text.body
    static let nameColor = AppColor.Text.primary
    static let detailFont = AppFont.Text.footnote
    static let detailColor = AppColor.Text.secondary
    static let badgeFont = AppFont.Number.label
    
}

#Preview {
    
    VStack {
        
        FoodRow(food: PreviewFoodService.foods[0])
        FoodRow(food: PreviewFoodService.foods[1])
        
    }
    .padding()
    .background(AppColor.Background.raised)
    
}
