// Bouton pleine largeur (composant « Button » du design system) : bouton natif « prominent », un style par variante Figma.

import SwiftUI

struct AppButton: View {
    
    // Variantes « Style » du composant Figma (Texte et Danger arriveront avec leurs écrans ; « Danger texte » pour supprimer le compte)
    enum Style {
        
        case primary
        case secondary
        case dangerText
        
    }
    
    let title: String
    var style: Style = .primary
    var isLoading = false
    let action: () -> Void
    
    var body: some View {
        
        // Danger texte : bouton sans fond ; les autres : bouton natif « prominent » en capsule
        if style == .dangerText {
            
            button
                .buttonStyle(.borderless)
            
        } else {
            
            button
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(background)
            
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
        case .dangerText : Styles.dangerText
            
        }
        
    }
    
    private var background: Color {
        
        switch style {
            
        case .primary : Styles.primaryBackground
        case .secondary, .dangerText : Styles.secondaryBackground
            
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
    // Danger texte : texte rouge, sans fond
    static let dangerText = AppColor.Status.dangerText
    
}

#Preview {
    
    VStack {
        
        AppButton(title: "Continuer") { }
        AppButton(title: "Continuer") { }.disabled(true)
        AppButton(title: "Se déconnecter", style: .secondary) { }
        AppButton(title: "Supprimer mon compte", style: .dangerText) { }
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
