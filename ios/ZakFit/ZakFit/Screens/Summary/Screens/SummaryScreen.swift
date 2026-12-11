// Résumé (onglet 1) : « Bonjour » et l'avatar de la barre du haut (bouton natif) qui ouvre le Profil ; le tableau de bord arrive avec F19.

import SwiftUI

struct SummaryScreen: View {
    
    @State private var isProfilePresented = false
    
    let profileService: any ProfileServicing
    let goalService: any GoalServicing
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            EmptyStateView(title: "Rien à afficher pour l'instant", message: "Ajoute un repas ou une activité avec le bouton +.", icon: .layoutGrid)
            
        }
        .padding(.horizontal, Styles.padding)
        .padding(.top, Styles.topPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Styles.background)
        .screenTitle("Bonjour")
        .toolbar {
            
            // Bouton natif de la barre du haut (verre d'iOS 26)
            ToolbarItem(placement: .topBarTrailing) {
                
                Button {
                    
                    isProfilePresented = true
                    
                } label: {
                    
                    AppImage.Icon.user.image
                    
                }
                .accessibilityLabel("Ouvrir le profil")
                .tint(Styles.toolbarButtonColor)
                
            }
            
        }
        .fullScreenCover(isPresented: $isProfilePresented) {
            
            ProfileScreen(profileService: profileService, goalService: goalService)
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xl4
    static let padding = AppToken.Spacing.xl3
    // 32 visibles entre la ligne du titre et le contenu (maquettes) : la barre native compte déjà une dizaine de points
    static let topPadding = AppToken.Spacing.xl4
    static let background = AppColor.Background.base
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    NavigationStack { SummaryScreen(profileService: PreviewProfileService(), goalService: PreviewGoalService()) }
        .environment(SessionStore(keychain: KeychainService(service: "Preview"), service: PreviewAuthService()))
    
}
