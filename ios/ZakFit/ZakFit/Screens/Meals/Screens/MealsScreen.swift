// Repas (onglet 2) : journal du jour ; les repas arrivent avec F16.

import SwiftUI

struct MealsScreen: View {
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            ScreenTitle(title: "Repas")
            
            EmptyStateView(title: "Aucun repas aujourd'hui", message: "Ajoute ton premier aliment avec le bouton +.", icon: .utensils)
            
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
    
    NavigationStack { MealsScreen() }
    
}
