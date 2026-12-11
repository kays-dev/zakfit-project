// Titre de section d'un formulaire (Doto, petites capitales), comme « IDENTITÉ » dans le Profil.

import SwiftUI

struct SectionTitle: View {
    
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
    
    static let font = AppFont.Number.label
    static let color = AppColor.Text.secondary
    
}

#Preview {
    
    SectionTitle(title: "Identité")
        .padding()
        .background(AppColor.Background.base)
    
}
