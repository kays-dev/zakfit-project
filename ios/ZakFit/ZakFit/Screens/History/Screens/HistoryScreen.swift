// Historique (onglet 4) : graphiques sur la semaine et le mois ; ils arrivent avec F20.

import SwiftUI

struct HistoryScreen: View {
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            EmptyStateView(title: "Pas encore d'historique", message: "Tes graphiques apparaîtront dès tes premiers repas et activités.", icon: .chartColumn)
            
        }
        .padding(.horizontal, Styles.padding)
        .padding(.top, Styles.topPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Styles.background)
        .screenTitle("Historique")
        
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
    
    NavigationStack { HistoryScreen() }
    
}
