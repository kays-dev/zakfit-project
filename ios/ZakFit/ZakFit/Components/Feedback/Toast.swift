// Toast : courte confirmation au-dessus de la barre d'onglets, qui se ferme seule (règle 1 du design system : 4 s) ; action facultative (« Annuler »).

import SwiftUI

struct Toast: View {
    
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?
    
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
            
            // Action soulignée, à droite (maquettes : « Annuler »)
            if let actionTitle, let action {
                
                Spacer(minLength: Styles.spacing)
                
                Button(actionTitle, action: action)
                    .zakfitFont(Styles.actionFont)
                    .underline()
                    .foregroundStyle(Styles.textColor)
                
            }
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .glassEffect(.regular, in: Capsule())
        .accessibilityElement(children: action == nil ? .combine : .contain)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs2
    static let horizontalPadding = AppToken.Spacing.l
    static let verticalPadding = AppToken.Spacing.s
    static let font = AppFont.Text.callout
    static let actionFont = AppFont.Text.footnote
    static let textColor = AppColor.Text.primary
    static let iconColor = AppColor.Status.successBase
    
}

#Preview {
    
    VStack {
        
        Toast(message: "Séance ajoutée")
        Toast(message: "Œuf, entier, cuit dur ajouté au déjeuner", actionTitle: "Annuler") { }
        
    }
        .padding()
        .background(AppColor.Background.base)
    
}
