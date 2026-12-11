// Bouton pleine largeur (composant « Button » du design system) : bouton natif en verre (Liquid Glass), un style par variante Figma.

import SwiftUI

struct AppButton: View {
    
    // Variantes « Style » du composant Figma (Texte et Danger arriveront avec leurs écrans)
    enum Style {
        
        case primary
        case secondary
        
    }
    
    let title: String
    var style: Style = .primary
    var isLoading = false
    let action: () -> Void
    
    var body: some View {
        
        // Principal : verre teinté orange ; secondaire : verre
        switch style {
            
        case .primary :
            button
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .tint(background)
            
        case .secondary :
            button
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
            
        }
        
    }
    
    private var button: some View {
        
        Button(action: action) {
            
            Group {
                
                if isLoading {
                    
                    ProgressView()
                        .tint(textColor)
                    
                } else {
                    
                    Text(title)
                        .zakfitFont(Styles.font)
                    
                }
                
            }
            .foregroundStyle(textColor)
            .frame(maxWidth: .infinity, minHeight: Styles.height)
            
        }
        
    }
    
    // Principal : orange, texte foncé ; secondaire : graphite, texte clair
    private var textColor: Color {
        
        switch style {
            
        case .primary : Styles.primaryText
        case .secondary : Styles.secondaryText
            
        }
        
    }
    
    private var background: Color {
        
        switch style {
            
        case .primary : Styles.primaryBackground
        case .secondary : Styles.secondaryBackground
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let font = AppFont.Text.callout
    static let height = AppToken.Size.touchTarget
    static let primaryText = AppColor.Accent.on
    static let primaryBackground = AppColor.Accent.graphic
    static let secondaryText = AppColor.Text.primary
    static let secondaryBackground = AppColor.Field.fill
    
}

#Preview {
    
    VStack {
        
        AppButton(title: "Continuer") { }
        AppButton(title: "Continuer") { }.disabled(true)
        AppButton(title: "Se déconnecter", style: .secondary) { }
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
