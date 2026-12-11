// Écran de lancement : le logo au centre, le temps de lire la session enregistrée.

import SwiftUI

struct LaunchScreen: View {
    
    var body: some View {
        
        AppImage.launchLogo
            .resizable()
            .scaledToFit()
            .frame(width: Styles.logoWidth)
            .accessibilityLabel("ZakFit. La forme, c'est pas sorcier, c'est Zak !")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Styles.background)
        
    }
    
}

fileprivate struct Styles {
    
    static let logoWidth = AppToken.Size.logoLarge
    static let background = AppColor.Background.base
    
}

#Preview {
    
    LaunchScreen()
    
}
