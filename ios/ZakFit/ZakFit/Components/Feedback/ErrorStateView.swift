// État d'erreur d'un écran : un message générique (APIError.message) et un bouton pour réessayer.

import SwiftUI

struct ErrorStateView: View {
    
    let message: String
    let onRetry: () -> Void
    
    var body: some View {
        
        ContentUnavailableView {
            
            Label {
                
                Text("Oups")
                    .zakfitFont(Styles.titleFont)
                    .foregroundStyle(Styles.titleColor)
                
            } icon: {
                
                AppImage.Icon.wifiOff.image
                    .foregroundStyle(Styles.iconColor)
                
            }
            
        } description: {
            
            Text(message)
                .zakfitFont(Styles.messageFont)
                .foregroundStyle(Styles.messageColor)
            
        } actions: {
            
            Button("Réessayer", action: onRetry)
                .zakfitFont(Styles.buttonFont)
                .tint(Styles.buttonColor)
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let titleFont = AppFont.Title.title2
    static let titleColor = AppColor.Text.primary
    static let messageFont = AppFont.Text.body
    static let messageColor = AppColor.Text.secondary
    static let iconColor = AppColor.Status.dangerText
    static let buttonFont = AppFont.Text.callout
    static let buttonColor = AppColor.Accent.text
    
}

#Preview {
    
    ErrorStateView(message: APIError.unreachable.message) { }
        .background(AppColor.Background.base)
    
}
