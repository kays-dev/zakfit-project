// État de chargement d'un écran : une roue et une phrase, le temps que l'API réponde.

import SwiftUI

struct LoadingView: View {
    
    var message = "Chargement…"
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            ProgressView()
                .tint(Styles.tint)
            
            Text(message)
                .zakfitFont(Styles.font)
                .foregroundStyle(Styles.color)
            
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let tint = AppColor.Accent.graphic
    static let font = AppFont.Text.footnote
    static let color = AppColor.Text.secondary
    
}

#Preview {
    
    LoadingView()
        .background(AppColor.Background.base)
    
}
