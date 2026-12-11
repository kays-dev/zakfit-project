// Ligne d'aliment (composant FoodResult) : emoji de la famille, nom, « kcal / 100 g », badge « À moi », bouton « + » ou coche.

import SwiftUI

struct FoodRow: View {
    
    let food: FoodResponse
    let isSelected: Bool
    let onTap: () -> Void
    
    @ScaledMetric(relativeTo: .body) private var emojiSize = AppToken.Size.touchTarget
    @ScaledMetric(relativeTo: .body) private var iconSize = AppToken.Size.iconSmall
    
    var body: some View {
        
        Button(action: onTap) {
            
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
                
                (isSelected ? AppImage.Icon.circleCheck.image : AppImage.Icon.plus.image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: iconSize, height: iconSize)
                    .foregroundStyle(isSelected ? Styles.selectedColor : Styles.nameColor)
                    .frame(width: emojiSize, height: emojiSize)
                    .background(Styles.circleFill, in: Circle())
                    .accessibilityHidden(true)
                
            }
            .contentShape(Rectangle())
            
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint(isSelected ? "Retirer de la sélection" : "Ajouter à la sélection")
        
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
    static let selectedColor = AppColor.Status.successBase
    
}

#Preview {
    
    VStack {
        
        FoodRow(food: PreviewFoodService.foods[0], isSelected: false) { }
        FoodRow(food: PreviewFoodService.foods[1], isSelected: true) { }
        
    }
    .padding()
    .background(AppColor.Background.raised)
    
}
