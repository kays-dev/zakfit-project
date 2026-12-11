// Bouton principal (orange, pleine largeur) : bouton natif « prominent » aux couleurs du design system.

import SwiftUI

struct PrimaryButton: View {
    
    let title: String
    var isLoading = false
    let action: () -> Void
    
    var body: some View {
        
        Button(action: action) {
            
            Group {
                
                if isLoading {
                    
                    ProgressView()
                        .tint(Styles.textColor)
                    
                } else {
                    
                    Text(title)
                        .zakfitFont(Styles.font)
                    
                }
                
            }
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
    static let textColor = AppColor.Accent.on
    static let background = AppColor.Accent.graphic
    static let height = AppToken.Size.touchTarget
    
}

#Preview {
    
    VStack {
        
        PrimaryButton(title: "Continuer") { }
        PrimaryButton(title: "Continuer") { }.disabled(true)
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
