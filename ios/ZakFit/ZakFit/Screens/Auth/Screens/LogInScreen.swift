// Écran de connexion : affiché sans session valide. Le formulaire arrive avec F05 (se connecter).

import SwiftUI

struct LogInScreen: View {
    
    // Message de session expirée, transmis par la session
    let errorMessage: String?
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            ScreenTitle(title: "Connexion")
            
            if let errorMessage {
                
                Text(errorMessage)
                    .zakfitFont(Styles.errorFont)
                    .foregroundStyle(Styles.errorColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
            }
            
            EmptyStateView(title: "Bientôt disponible", message: "La connexion arrive dans une prochaine version de l'app.", icon: .user)
            
            AppImage.launchLogo
                .resizable()
                .scaledToFit()
                .frame(width: Styles.logoWidth)
                .accessibilityHidden(true)
            
        }
        .padding(Styles.padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Styles.background)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xl4
    static let padding = AppToken.Spacing.xl3
    static let errorFont = AppFont.Text.callout
    static let errorColor = AppColor.Status.dangerText
    static let logoWidth = AppToken.Size.logoSmall
    static let background = AppColor.Background.base
    
}

#Preview {
    
    LogInScreen(errorMessage: "Ta session a expiré. Reconnecte-toi.")
    
}
