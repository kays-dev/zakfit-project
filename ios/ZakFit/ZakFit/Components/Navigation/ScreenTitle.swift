// Grand titre d'un écran (Instrument Serif), aligné à gauche comme dans les maquettes ; `.screenTitle(_:)` le place dans la barre du haut, sur la ligne des boutons.

import SwiftUI

struct ScreenTitle: View {
    
    let title: String
    
    var body: some View {
        
        Text(title)
            .zakfitFont(Styles.font)
            .foregroundStyle(Styles.color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
        
    }
    
}

extension View {
    
    // Titre dans la barre de navigation native, à gauche, sans fond de verre : aligné avec les boutons du haut (maquettes)
    func screenTitle(_ title: String) -> some View {
        
        self
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                
                ToolbarItem(placement: .topBarLeading) {
                    
                    // La barre laisse 16 à gauche ; + 4 pour la marge de 20 des écrans
                    ScreenTitle(title: title)
                        .fixedSize()
                        .padding(.leading, AppToken.Spacing.xs3)
                    
                }
                .sharedBackgroundVisibility(.hidden)
                
            }
        
    }
    
}

fileprivate struct Styles {
    
    static let font = AppFont.Title.largeTitle
    static let color = AppColor.Text.primary
    
}

#Preview {
    
    ScreenTitle(title: "Repas")
        .padding()
        .background(AppColor.Background.base)
    
}
