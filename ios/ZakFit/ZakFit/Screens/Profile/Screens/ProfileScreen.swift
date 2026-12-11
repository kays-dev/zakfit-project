// Profil (sheet plein écran, ouverte par l'avatar du Résumé) : son contenu arrive avec F07.

import SwiftUI

struct ProfileScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        
        NavigationStack {
            
            VStack(spacing: Styles.spacing) {
                
                ScreenTitle(title: "Profil")
                
                EmptyStateView(title: "Bientôt disponible", message: "Ton profil, ton compte et tes objectifs arrivent dans une prochaine version de l'app.", icon: .user)
                
            }
            .padding(Styles.padding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Styles.background)
            .toolbar {
                
                // Bouton de fermeture natif (croix système, verre d'iOS 26)
                ToolbarItem(placement: .topBarTrailing) {
                    
                    Button(role: .close) { dismiss() }
                        .accessibilityLabel("Fermer")
                        .tint(Styles.toolbarButtonColor)
                    
                }
                
            }
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xl4
    static let padding = AppToken.Spacing.xl3
    static let background = AppColor.Background.base
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    ProfileScreen()
    
}
