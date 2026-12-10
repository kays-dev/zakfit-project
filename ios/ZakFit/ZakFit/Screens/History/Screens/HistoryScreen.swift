// Historique (onglet 4) : graphiques sur la semaine et le mois ; ils arrivent avec F20.

import SwiftUI

struct HistoryScreen: View {
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            ScreenTitle(title: "Historique")
            
            EmptyStateView(title: "Pas encore d'historique", message: "Tes graphiques apparaîtront dès tes premiers repas et activités.", icon: .chartColumn)
            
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
    
    NavigationStack { HistoryScreen() }
    
}
