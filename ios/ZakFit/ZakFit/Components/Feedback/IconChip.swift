// Pastille d'icône (composant IconChip, domaines Aliment et Neutre) : rond vert devant le titre d'un repas, en grand dans un état vide ; neutre devant le mois du calendrier.

import SwiftUI

struct IconChip: View {
    
    // Domaines du composant Figma : Aliment (vert), Neutre (graphite)
    enum Tone {
        
        case food
        case neutral
        
    }
    
    let icon: AppImage.Icon
    var isLarge = false
    var tone: Tone = .food
    
    @ScaledMetric(relativeTo: .title2) private var size = AppToken.Size.iconChip
    @ScaledMetric(relativeTo: .title2) private var iconSize = AppToken.Size.iconSmall
    @ScaledMetric(relativeTo: .title2) private var largeSize = AppToken.Size.iconChipLarge
    @ScaledMetric(relativeTo: .title2) private var largeIconSize = AppToken.Size.iconLarge
    
    var body: some View {
        
        icon.image
            .resizable()
            .scaledToFit()
            .frame(width: isLarge ? largeIconSize : iconSize, height: isLarge ? largeIconSize : iconSize)
            .foregroundStyle(tone == .food ? Styles.iconColor : Styles.neutralIconColor)
            .frame(width: isLarge ? largeSize : size, height: isLarge ? largeSize : size)
            .background(tone == .food ? Styles.fill : Styles.neutralFill, in: Circle())
            .accessibilityHidden(true)
        
    }
    
}

fileprivate struct Styles {
    
    static let fill = AppColor.Food.softFill
    static let iconColor = AppColor.Food.text
    static let neutralFill = AppColor.Background.raised
    static let neutralIconColor = AppColor.Text.primary
    
}

#Preview {
    
    HStack {
        
        IconChip(icon: .sunrise)
        IconChip(icon: .moonStar, isLarge: true)
        
    }
    .padding()
    .background(AppColor.Background.surface)
    
}
