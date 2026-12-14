// Badge (composant Badge, tons Aliment et Activité) : icône et mot en capitales Doto, couleurs pastel ; ex. « ☀ DÉJEUNER » dans le cadre des aliments choisis, « 45 MIN » sur une séance.

import SwiftUI

struct Badge: View {
    
    // Tons du composant Figma : Aliment (vert), Activité (violet)
    enum Tone {
        
        case food
        case activity
        
    }
    
    let title: String
    var icon: AppImage.Icon? = .check
    var tone: Tone = .food
    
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
        .foregroundStyle(tone == .food ? Styles.text : Styles.activityText)
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .background(tone == .food ? Styles.fill : Styles.activityFill, in: Capsule())
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs
    static let horizontalPadding = AppToken.Spacing.s
    static let verticalPadding = AppToken.Spacing.xs
    static let font = AppFont.Number.label
    static let text = AppColor.Food.softText
    static let fill = AppColor.Food.softFill
    static let activityText = AppColor.Activity.softText
    static let activityFill = AppColor.Activity.softFill
    
}

#Preview {
    
    Badge(title: "Déjeuner")
        .padding()
        .background(AppColor.Background.raised)
    
}
