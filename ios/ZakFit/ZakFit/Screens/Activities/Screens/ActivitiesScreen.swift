// Activités (onglet 3) : historique des séances ; il arrive avec F18.

import SwiftUI

struct ActivitiesScreen: View {
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            EmptyStateView(title: "Aucune activité pour l'instant", message: "Ajoute ta première séance avec le bouton +.", icon: .activity)
            
        }
        .padding(.horizontal, Styles.padding)
        .padding(.top, Styles.topPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Styles.background)
        .screenTitle("Activités")
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xl4
    static let padding = AppToken.Spacing.xl3
    // 32 visibles entre la ligne du titre et le contenu (maquettes) : la barre native compte déjà une dizaine de points
    static let topPadding = AppToken.Spacing.xl4
    static let background = AppColor.Background.base
    
}

#Preview {
    
    NavigationStack { ActivitiesScreen() }
    
}
