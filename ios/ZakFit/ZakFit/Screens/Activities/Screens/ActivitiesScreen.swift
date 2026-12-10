// Activités (onglet 3) : historique des séances ; il arrive avec F18.

import SwiftUI

struct ActivitiesScreen: View {
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            ScreenTitle(title: "Activités")
            
            EmptyStateView(title: "Aucune activité pour l'instant", message: "Ajoute ta première séance avec le bouton +.", icon: .activity)
            
        }
        .padding(Styles.padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Styles.background)
        .toolbar(.hidden, for: .navigationBar)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xl4
    static let padding = AppToken.Spacing.xl3
    static let background = AppColor.Background.base
    
}

#Preview {
    
    NavigationStack { ActivitiesScreen() }
    
}
