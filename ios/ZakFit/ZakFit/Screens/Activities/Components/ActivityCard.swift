// Carte d'une séance (composant ActivityCard) : pastille du type, nom, badge de durée ; date et heure, calories saisies ou « — ».

import SwiftUI

struct ActivityCard: View {
    
    let activity: ActivityResponse
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            HStack(spacing: Styles.innerSpacing) {
                
                IconChip(icon: activity.activityType.icon, tone: .activity)
                
                Text(activity.activityType.title)
                    .zakfitFont(Styles.titleFont)
                    .foregroundStyle(Styles.primaryColor)
                    .lineLimit(1)
                
                Spacer(minLength: Styles.innerSpacing)
                
                Badge(title: "\(activity.durationMin) min", icon: nil, tone: .activity)
                
            }
            
            HStack(alignment: .lastTextBaseline, spacing: Styles.innerSpacing) {
                
                VStack(alignment: .leading, spacing: Styles.textSpacing) {
                    
                    Text(Self.whenText(activity.performedAt))
                        .zakfitFont(Styles.whenFont)
                        .foregroundStyle(Styles.primaryColor)
                    
                    Text(activity.burnedCalories == nil ? "Sans calories" : "Calories saisies")
                        .zakfitFont(Styles.captionFont)
                        .foregroundStyle(Styles.secondaryColor)
                    
                }
                
                Spacer(minLength: Styles.innerSpacing)
                
                HStack(alignment: .firstTextBaseline, spacing: Styles.textSpacing) {
                    
                    Text(activity.burnedCalories.map { "\($0)" } ?? "—")
                        // Le tiret en police du texte : en Doto il se lit « -- »
                        .zakfitFont(activity.burnedCalories == nil ? Styles.missingFont : Styles.valueFont)

                    Text("kcal")
                        .zakfitFont(Styles.unitFont)
                    
                }
                .foregroundStyle(Styles.valueColor)
                // VoiceOver : « 320 kcal » ou « calories non saisies » (pas « tiret »)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(activity.burnedCalories.map { "\($0) kcal" } ?? "calories non saisies")
                
            }
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .background(Styles.background, in: RoundedRectangle(cornerRadius: Styles.radius))
        .accessibilityElement(children: .combine)
        
    }
    
    //« Jeudi 11 déc. · 18:30 » (« 1er » le premier du mois)
    static func whenText(_ date: Date, calendar: Calendar = .current) -> String {
        
        let style = Date.FormatStyle(locale: Locale(identifier: "fr_FR"), calendar: calendar, timeZone: calendar.timeZone)
        let weekday = date.formatted(style.weekday(.wide))
        let day = calendar.component(.day, from: date)
        
        return "\(weekday.prefix(1).uppercased())\(weekday.dropFirst()) \(day == 1 ? "1er" : "\(day)") \(date.formatted(style.month(.abbreviated))) · \(date.formatted(style.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)))"
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.m
    static let innerSpacing = AppToken.Spacing.m
    static let textSpacing = AppToken.Spacing.xs3
    static let horizontalPadding = AppToken.Spacing.xl2
    static let verticalPadding = AppToken.Spacing.xl
    static let radius = AppToken.Radius.card
    static let background = AppColor.Background.surface
    static let titleFont = AppFont.Title.title2
    static let whenFont = AppFont.Text.body
    static let captionFont = AppFont.Text.caption
    static let valueFont = AppFont.Number.numberM
    static let missingFont = AppFont.Text.body
    static let unitFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let valueColor = AppColor.Activity.text
    
}

#Preview {
    
    VStack {
        
        ActivityCard(activity: ActivityResponse(id: UUID(), activityType: ActivityTypeResponse(id: UUID(), name: "running"), performedAt: Date(), durationMin: 45, burnedCalories: 410))
        ActivityCard(activity: ActivityResponse(id: UUID(), activityType: ActivityTypeResponse(id: UUID(), name: "yoga"), performedAt: Date(), durationMin: 30, burnedCalories: nil))
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
