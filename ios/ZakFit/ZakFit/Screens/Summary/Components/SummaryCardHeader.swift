// En-tête d'une carte du Résumé : pastille d'icône et titre en Doto petites capitales (« AUJOURD'HUI », « NUTRITION », « ACTIVITÉ »).

import SwiftUI

struct SummaryCardHeader: View {
    
    let icon: AppImage.Icon
    let title: String
    var tone: IconChip.Tone = .neutral
    
    var body: some View {
        
        HStack(spacing: Styles.spacing) {
            
            IconChip(icon: icon, tone: tone)
            
            Text(title)
                .zakfitFont(Styles.font)
                .foregroundStyle(Styles.color)
            
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs
    static let font = AppFont.Number.label
    static let color = AppColor.Text.secondary
    
}

#Preview {
    
    SummaryCardHeader(icon: .flame, title: "Aujourd'hui")
        .padding()
        .background(AppColor.Background.surface)
    
}
