// Bouton à sa taille avec une icône (composant Button, styles Texte, Secondaire et Danger texte) : « + Ajouter un aliment » des cartes de repas et des états vides, « Supprimer » d'un repas.

import SwiftUI

struct InlineButton: View {
    
    // Texte : sans fond, gris (cartes) ; secondaire : verre (état vide) ; danger : sans fond, rouge (supprimer)
    enum Style {
        
        case text
        case secondary
        case danger
            
    }
    
    let title: String
    let icon: AppImage.Icon
    var style: Style = .text
    let action: () -> Void
    
    @ScaledMetric(relativeTo: .callout) private var iconSize = AppToken.Size.iconSmall
    
    var body: some View {
        
        switch style {
            
        case .text, .danger :
            button
                .buttonStyle(.borderless)
                
        case .secondary :
            button
                .padding(.horizontal, Styles.horizontalPadding)
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
                
        }
        
    }
    
    private var color: Color {
        
        switch style {
            
        case .text : Styles.textColor
        case .secondary : Styles.secondaryColor
        case .danger : Styles.dangerColor
            
        }
        
    }
    
    private var button: some View {
        
        Button(action: action) {
            
            HStack(spacing: Styles.spacing) {
                
                icon.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: iconSize, height: iconSize)
                    .accessibilityHidden(true)
                    
                Text(title)
                    .zakfitFont(Styles.font)
                    
            }
            .foregroundStyle(color)
            .padding(.horizontal, style == .secondary ? Styles.none : Styles.textPadding)
            .frame(minHeight: Styles.height)
            .contentShape(Rectangle())
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs
    static let horizontalPadding = AppToken.Spacing.xs3
    static let textPadding = AppToken.Spacing.xs
    static let none = AppToken.Spacing.none
    static let height = AppToken.Size.touchTarget
    static let font = AppFont.Text.callout
    static let textColor = AppColor.Text.secondary
    static let secondaryColor = AppColor.Text.primary
    static let dangerColor = AppColor.Status.dangerText
    
}

#Preview {
    
    VStack {
        
        InlineButton(title: "Ajouter un aliment", icon: .plus) { }
        InlineButton(title: "Ajouter un aliment", icon: .plus, style: .secondary) { }
        InlineButton(title: "Supprimer", icon: .trash, style: .danger) { }
        
    }
    .padding()
    .background(AppColor.Background.surface)
    
}
