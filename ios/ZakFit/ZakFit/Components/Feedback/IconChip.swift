// Pastille d'icône (composant IconChip) : rond vert devant le titre d'un repas, en grand dans un état vide.

import SwiftUI

struct IconChip: View {
    
    let icon: AppImage.Icon
    var isLarge = false
    
    @ScaledMetric(relativeTo: .title2) private var size = AppToken.Size.iconChip
    @ScaledMetric(relativeTo: .title2) private var iconSize = AppToken.Size.iconSmall
    @ScaledMetric(relativeTo: .title2) private var largeSize = AppToken.Size.iconChipLarge
    @ScaledMetric(relativeTo: .title2) private var largeIconSize = AppToken.Size.iconLarge
    
    var body: some View {
        
        icon.image
            .resizable()
            .scaledToFit()
            .frame(width: isLarge ? largeIconSize : iconSize, height: isLarge ? largeIconSize : iconSize)
            .foregroundStyle(Styles.iconColor)
            .frame(width: isLarge ? largeSize : size, height: isLarge ? largeSize : size)
            .background(Styles.fill, in: Circle())
            .accessibilityHidden(true)
        
    }
    
}

fileprivate struct Styles {
    
    static let fill = AppColor.Food.softFill
    static let iconColor = AppColor.Food.text
    
}

#Preview {
    
    HStack {
        
        IconChip(icon: .sunrise)
        IconChip(icon: .moonStar, isLarge: true)
        
    }
    .padding()
    .background(AppColor.Background.surface)
    
}
