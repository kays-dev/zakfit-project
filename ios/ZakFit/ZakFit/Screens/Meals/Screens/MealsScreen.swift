// Repas (onglet 2) : journal du jour ; les repas arrivent avec F16.

import SwiftUI

struct MealsScreen: View {
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            EmptyStateView(title: "Aucun repas aujourd'hui", message: "Ajoute ton premier aliment avec le bouton +.", icon: .utensils)
            
        }
        .padding(.horizontal, Styles.padding)
        .padding(.top, Styles.topPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Styles.background)
        .screenTitle("Repas")
        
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
    
    NavigationStack { MealsScreen() }
    
}
