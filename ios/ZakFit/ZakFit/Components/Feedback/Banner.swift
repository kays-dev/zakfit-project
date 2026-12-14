// Encadré d'erreur d'un formulaire (fond rouge pâle) : un titre et ce qu'il faut faire, placé juste avant le bouton.

import SwiftUI

struct ErrorBanner: View {
    
    let title: String
    let message: String
    
    var body: some View {
        
        HStack(alignment: .top, spacing: Styles.spacing) {
            
            AppImage.Icon.circleExclamationPoint.image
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
        // VoiceOver annonce l'erreur dès qu'elle apparaît
        .onAppear {
            
            AccessibilityNotification.Announcement("\(title). \(message)").post()
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let textSpacing = AppToken.Spacing.xs3
    static let padding = AppToken.Spacing.l
    static let radius = AppToken.Radius.m
    static let icon = AppToken.Size.iconSmall
    static let titleFont = AppFont.Text.subhead
    static let titleColor = AppColor.Status.dangerSoftText
    static let messageFont = AppFont.Text.footnote
    static let messageColor = AppColor.Status.dangerSoftText
    static let fill = AppColor.Status.dangerSoftFill
    
}

#Preview {
    
    ErrorBanner(title: "Identifiants invalides", message: "Vérifie ton e-mail et ton mot de passe.")
        .padding()
        .background(AppColor.Background.base)
    
}
