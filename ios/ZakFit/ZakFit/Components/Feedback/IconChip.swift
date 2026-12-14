// Pastille d'icône (composant IconChip, domaines Aliment, Activité et Neutre) : rond vert devant le titre d'un repas, en grand dans un état vide ; violet devant le type d'une séance ; neutre devant le mois du calendrier.

import SwiftUI

struct IconChip: View {
    
    // Domaines du composant Figma : Aliment (vert), Activité (violet), Neutre (graphite)
    enum Tone {
        
        case food
        case activity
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
            .foregroundStyle(iconColor)
            .frame(width: isLarge ? largeSize : size, height: isLarge ? largeSize : size)
            .background(fill, in: Circle())
            .accessibilityHidden(true)
        
    }
    
    private var iconColor: Color {
        
        switch tone {
        
        case .food : Styles.iconColor
        case .activity : Styles.activityIconColor
        case .neutral : Styles.neutralIconColor
            
        }
        
    }
    
    private var fill: Color {
        
        switch tone {
        
        case .food : Styles.fill
        case .activity : Styles.activityFill
        case .neutral : Styles.neutralFill
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let fill = AppColor.Food.softFill
    static let iconColor = AppColor.Food.text
    static let activityFill = AppColor.Activity.softFill
    static let activityIconColor = AppColor.Activity.softText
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
