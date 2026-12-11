// Bouton du menu « + » : un rond clair avec l'icône, et le libellé dessous.

import SwiftUI

struct AddMenuButton: View {
    
    let action: AddMenuAction
    let onTap: () -> Void
    
    var body: some View {
        
        Button(action: onTap) {
            
            VStack(spacing: Styles.spacing) {
                
                action.icon.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: Styles.iconSize, height: Styles.iconSize)
                    .foregroundStyle(Styles.iconColor)
                    .frame(width: Styles.circleSize, height: Styles.circleSize)
                    .background(Styles.circleColor, in: Circle())
                
                Text(action.title)
                    .zakfitFont(Styles.font)
                    .foregroundStyle(Styles.textColor)
                    .multilineTextAlignment(.center)
                
            }
            .frame(maxWidth: .infinity)
            
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(action.title)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs2
    static let iconSize = AppToken.Size.icon
    static let circleSize = AppToken.Size.menuButton
    static let circleColor = AppColor.Component.menuButton
    static let iconColor = AppColor.Component.onMenuButton
    static let font = AppFont.Text.footnote
    static let textColor = AppColor.Text.primary
    
}

#Preview {
    
    AddMenuButton(action: .searchFood) { }
        .padding()
        .background(AppColor.Background.base)
    
}
