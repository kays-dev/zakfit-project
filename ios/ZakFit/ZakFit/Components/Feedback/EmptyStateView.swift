// État vide d'un écran : une icône, une phrase qui dit quoi faire, jamais un écran blanc.

import SwiftUI

struct EmptyStateView: View {
    
    let title: String
    let message: String
    let icon: AppImage.Icon
    
    var body: some View {
        
        ContentUnavailableView {
            
            Label {
                
                Text(title)
                    .zakfitFont(Styles.titleFont)
                    .foregroundStyle(Styles.titleColor)
                
            } icon: {
                
                icon.image
                    .foregroundStyle(Styles.iconColor)
                
            }
            
        } description: {
            
            Text(message)
                .zakfitFont(Styles.messageFont)
                .foregroundStyle(Styles.messageColor)
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let titleFont = AppFont.Title.title2
    static let titleColor = AppColor.Text.primary
    static let messageFont = AppFont.Text.body
    static let messageColor = AppColor.Text.secondary
    static let iconColor = AppColor.Text.tertiary
    
}

#Preview {
    
    EmptyStateView(title: "Aucun repas aujourd'hui", message: "Ajoute ton premier aliment avec le bouton +.", icon: .utensils)
        .background(AppColor.Background.base)
    
}
