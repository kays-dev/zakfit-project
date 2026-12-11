// Grand titre d'un écran d'onglet (Instrument Serif), aligné à gauche comme dans les maquettes.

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

fileprivate struct Styles {
    
    static let font = AppFont.Title.largeTitle
    static let color = AppColor.Text.primary
    
}

#Preview {
    
    ScreenTitle(title: "Repas")
        .padding()
        .background(AppColor.Background.base)
    
}
