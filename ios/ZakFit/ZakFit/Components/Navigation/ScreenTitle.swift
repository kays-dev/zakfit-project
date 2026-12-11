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
                    
                    ScreenTitle(title: title)
                        .fixedSize()
                        .padding(.leading, Styles.toolbarLeadingOffset)
                    
                }
                .sharedBackgroundVisibility(.hidden)
                
            }
        
    }
    
}

fileprivate struct Styles {
    
    static let font = AppFont.Title.largeTitle
    static let color = AppColor.Text.primary
    // Titre dans la barre : 16 laissés par la barre + 4 = marge de 20 des écrans
    static let toolbarLeadingOffset = AppToken.Spacing.xs3
    
}

#Preview {
    
    ScreenTitle(title: "Repas")
        .padding()
        .background(AppColor.Background.base)
    
}
