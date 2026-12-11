// Modale provisoire d'une action du menu « + » : titre à gauche, fermeture native à droite, en attendant l'écran de son ticket.

import SwiftUI

struct ComingSoonScreen: View {
    
    let action: AddMenuAction
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        
        NavigationStack {
            
            VStack(alignment: .leading, spacing: Styles.spacing) {
                
                Text(action.title)
                    .zakfitFont(Styles.titleFont)
                    .foregroundStyle(Styles.titleColor)
                    .accessibilityAddTraits(.isHeader)
                
                EmptyStateView(title: "Bientôt disponible", message: "Cet écran arrive dans une prochaine version de l'app.", icon: action.icon)
                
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
    static let titleFont = AppFont.Title.title1
    static let titleColor = AppColor.Text.primary
    static let background = AppColor.Background.base
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    ComingSoonScreen(action: .searchFood)
    
}
