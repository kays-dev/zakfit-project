// Encart d'information (icône « i », titre en gras, texte) : objectif de départ de l'onboarding, conseils.

import SwiftUI

struct InfoCard: View {
    
    let title: String
    let message: String
    
    var body: some View {
        
        HStack(alignment: .top, spacing: Styles.spacing) {
            
            AppImage.Icon.info.image
                .resizable()
                .scaledToFit()
                .frame(width: Styles.icon, height: Styles.icon)
                .foregroundStyle(Styles.titleColor)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: Styles.textSpacing) {
                
                Text(title)
                    .zakfitFont(Styles.titleFont)
                    .foregroundStyle(Styles.titleColor)
                
                Text(message)
                    .zakfitFont(Styles.messageFont)
                    .foregroundStyle(Styles.messageColor)
                
            }
            
            Spacer(minLength: 0)
            
        }
        .padding(Styles.padding)
        .background(Styles.fill, in: RoundedRectangle(cornerRadius: Styles.radius))
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let textSpacing = AppToken.Spacing.xs3
    static let padding = AppToken.Spacing.l
    static let radius = AppToken.Radius.m
    static let icon = AppToken.Size.iconSmall
    static let titleFont = AppFont.Text.subhead
    static let titleColor = AppColor.Text.primary
    static let messageFont = AppFont.Text.footnote
    static let messageColor = AppColor.Text.secondary
    static let fill = AppColor.Status.neutralSoftFill
    
}

#Preview {
    
    InfoCard(title: "Ton objectif de départ : 2030 kcal", message: "Calculé depuis ton profil (Mifflin-St Jeor). Modifiable dans Objectifs.")
        .padding()
        .background(AppColor.Background.base)
    
}
