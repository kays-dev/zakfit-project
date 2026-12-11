// Toast : courte confirmation au-dessus de la barre d'onglets, qui se ferme seule (règle 1 du design system : 4 s).

import SwiftUI

struct Toast: View {
    
    let message: String
    
    @ScaledMetric(relativeTo: .body) private var iconSize = AppToken.Size.iconSmall
    
    var body: some View {
        
        HStack(spacing: Styles.spacing) {
            
            AppImage.Icon.circleCheck.image
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .foregroundStyle(Styles.iconColor)
                .accessibilityHidden(true)
            
            Text(message)
                .zakfitFont(Styles.font)
                .foregroundStyle(Styles.textColor)
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .glassEffect(.regular, in: Capsule())
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs2
    static let horizontalPadding = AppToken.Spacing.l
    static let verticalPadding = AppToken.Spacing.s
    static let font = AppFont.Text.callout
    static let textColor = AppColor.Text.primary
    static let iconColor = AppColor.Status.successBase
    
}

#Preview {
    
    Toast(message: "Séance ajoutée")
        .padding()
        .background(AppColor.Background.base)
    
}
