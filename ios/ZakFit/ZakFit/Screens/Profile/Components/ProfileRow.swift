// Ligne du Profil : icône ronde, titre, valeur à droite, chevron si elle ouvre une vue (« Compte » ; « Mesures » est en lecture seule).

import SwiftUI

struct ProfileRow: View {
    
    let icon: AppImage.Icon
    let title: String
    let value: String
    var showsChevron = true
    
    @ScaledMetric(relativeTo: .body) private var iconSize = AppToken.Size.iconSmall
    @ScaledMetric(relativeTo: .body) private var circleSize = AppToken.Size.touchTarget
    
    var body: some View {
        
        HStack(spacing: Styles.spacing) {
            
            icon.image
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .foregroundStyle(Styles.iconColor)
                .frame(width: circleSize, height: circleSize)
                .background(Styles.circleFill, in: Circle())
                .accessibilityHidden(true)
            
            Text(title)
                .zakfitFont(Styles.titleFont)
                .foregroundStyle(Styles.titleColor)
            
            Spacer()
            
            Text(value)
                .zakfitFont(Styles.valueFont)
                .foregroundStyle(Styles.valueColor)
            
            if showsChevron {
                
                AppImage.Icon.chevronRight.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: iconSize, height: iconSize)
                    .foregroundStyle(Styles.titleColor)
                    .accessibilityHidden(true)
                
            }
            
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let iconColor = AppColor.Text.primary
    static let circleFill = AppColor.Field.fill
    static let titleFont = AppFont.Text.body
    static let titleColor = AppColor.Text.primary
    static let valueFont = AppFont.Text.footnote
    static let valueColor = AppColor.Text.secondary
    
}

#Preview {
    
    VStack(spacing: AppToken.Spacing.l) {
        
        ProfileRow(icon: .user, title: "Compte", value: "Kayla Stanford")
        ProfileRow(icon: .ruler, title: "Mesures", value: "168 cm · 72 kg", showsChevron: false)
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
