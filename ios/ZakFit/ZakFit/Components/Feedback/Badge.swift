// Badge (composant Badge, ton Aliment) : icône et mot en capitales Doto, couleurs pastel ; ex. « ☀ DÉJEUNER » (icône du repas) dans le cadre des aliments choisis.

import SwiftUI

struct Badge: View {
    
    let title: String
    var icon: AppImage.Icon? = .check
    
    @ScaledMetric(relativeTo: .caption) private var iconSize = AppToken.Size.iconMini
    
    var body: some View {
        
        HStack(spacing: Styles.spacing) {
            
            if let icon {
                
                icon.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: iconSize, height: iconSize)
                    .accessibilityHidden(true)
                
            }
            
            // Toujours sur une ligne (« PETIT-DÉJ. »)
            Text(title)
                .zakfitFont(Styles.font)
                .lineLimit(1)
                .fixedSize()
            
        }
        .foregroundStyle(Styles.text)
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .background(Styles.fill, in: Capsule())
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs
    static let horizontalPadding = AppToken.Spacing.s
    static let verticalPadding = AppToken.Spacing.xs
    static let font = AppFont.Number.label
    static let text = AppColor.Food.softText
    static let fill = AppColor.Food.softFill
    
}

#Preview {
    
    Badge(title: "Déjeuner")
        .padding()
        .background(AppColor.Background.raised)
    
}
