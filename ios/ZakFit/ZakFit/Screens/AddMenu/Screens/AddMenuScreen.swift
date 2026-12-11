// Menu « + » : carte de verre sans titre, au-dessus de la barre d'onglets, avec les trois raccourcis d'ajout.

import SwiftUI

struct AddMenuScreen: View {
    
    let onSelect: (AddMenuAction) -> Void
    
    var body: some View {
        
        HStack(alignment: .top, spacing: Styles.spacing) {
            
            ForEach(AddMenuAction.allCases) { action in
                
                AddMenuButton(action: action) {
                    
                    onSelect(action)
                    
                }
                
            }
            
        }
        .padding(.vertical, Styles.verticalPadding)
        .padding(.horizontal, Styles.horizontalPadding)
        .glassEffect(.regular, in: .rect(cornerRadius: Styles.radius))
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let verticalPadding = AppToken.Spacing.xl4
    static let horizontalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    
}

#Preview {
    
    AddMenuScreen { _ in }
        .padding()
        .background(AppColor.Background.base)
    
}
