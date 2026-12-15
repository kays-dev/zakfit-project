// Séance en version courte du Résumé (composant ActivityCardCompact) : pastille et type, heure et kcal, badge de durée.

import SwiftUI

struct ActivityCardCompact: View {
    
    let activity: ActivityResponse
    
    var body: some View {
        
        HStack(spacing: Styles.spacing) {
            
            IconChip(icon: activity.activityType.icon, tone: .activity)
            
            VStack(alignment: .leading, spacing: Styles.textSpacing) {
                
                Text(activity.activityType.title)
                    .zakfitFont(Styles.titleFont)
                    .foregroundStyle(Styles.primaryColor)
                    .lineLimit(1)
                
                Text(detail)
                    .zakfitFont(Styles.detailFont)
                    .foregroundStyle(Styles.secondaryColor)
                
            }
            
            Spacer(minLength: Styles.spacing)
            
            Badge(title: "\(activity.durationMin) min", icon: nil, tone: .activity)
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Styles.background, in: RoundedRectangle(cornerRadius: Styles.radius))
        .accessibilityElement(children: .combine)
        
    }
    
    // « 18:30 · 410 kcal » ; l'heure seule sans calories
    private var detail: String {
        
        let time = activity.performedAt.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: Locale(identifier: "fr_FR")))
        
        return activity.burnedCalories.map { "\(time) · \($0) kcal" } ?? time
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let textSpacing = AppToken.Spacing.none
    static let horizontalPadding = AppToken.Spacing.xl2
    static let verticalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    static let background = AppColor.Background.surface
    static let titleFont = AppFont.Title.title2
    static let detailFont = AppFont.Text.caption
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    
}

#Preview {
    
    ActivityCardCompact(activity: ActivityResponse(id: UUID(), activityType: PreviewActivityService.types[0], performedAt: Date(), durationMin: 45, burnedCalories: 410))
        .padding()
        .background(AppColor.Background.base)
    
}
