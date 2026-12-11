// Bouton secondaire (graphite, pleine largeur) : même bouton natif que le principal, pour une action moins importante (« Se déconnecter »).

import SwiftUI

struct SecondaryButton: View {
    
    let title: String
    let action: () -> Void
    
    var body: some View {
        
        Button(action: action) {
            
            Text(title)
                .zakfitFont(Styles.font)
                .foregroundStyle(Styles.textColor)
                .frame(maxWidth: .infinity, minHeight: Styles.height)
            
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(Styles.background)
        
    }
    
}

fileprivate struct Styles {
    
    static let font = AppFont.Text.callout
    static let textColor = AppColor.Text.primary
    static let background = AppColor.Field.fill
    static let height = AppToken.Size.touchTarget
    
}

#Preview {
    
    VStack {
        
        SecondaryButton(title: "Se déconnecter") { }
        SecondaryButton(title: "Se déconnecter") { }.disabled(true)
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
