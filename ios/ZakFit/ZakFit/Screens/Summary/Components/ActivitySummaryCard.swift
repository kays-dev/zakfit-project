// Carte « Activité » du Résumé (composant ActivitySummaryCard) : minutes du jour, minutes de la semaine face à l'objectif, séances, dernière séance.

import SwiftUI

struct ActivitySummaryCard: View {
    
    let minutes: String
    let weekMinutes: String
    let weekProgress: Double
    let sessions: String
    // nil : aucune séance cette semaine, la ligne est masquée
    let lastActivity: String?
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            SummaryCardHeader(icon: .dumbbell, title: "Activité", tone: .activity)
            
            HStack(alignment: .firstTextBaseline, spacing: Styles.inlineSpacing) {
                
                Text(minutes)
                    .zakfitFont(Styles.figureFont)
                    .foregroundStyle(Styles.primaryColor)
                
                Text("min aujourd'hui")
                    .zakfitFont(Styles.captionFont)
                    .foregroundStyle(Styles.secondaryColor)
                
            }
            .accessibilityElement(children: .combine)
            
            VStack(alignment: .leading, spacing: Styles.inlineSpacing) {
                
                MacroBar(title: "Cette semaine", progress: weekProgress, value: weekMinutes, layout: .normal, color: Styles.barColor)
                
                HStack(spacing: Styles.inlineSpacing) {
                    
                    AppImage.Icon.calendarCheck.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: Styles.iconSize, height: Styles.iconSize)
                        .accessibilityHidden(true)
                    
                    Text(sessions)
                        .zakfitFont(Styles.captionFont)
                    
                }
                .foregroundStyle(Styles.sessionsColor)
                .padding(.top, Styles.sessionsTopPadding)
                
            }
            .padding(.top, Styles.weekTopPadding)
            
            if let lastActivity {
                
                Rectangle()
                    .fill(Styles.divider)
                    .frame(height: Styles.dividerHeight)
                
                HStack {
                    
                    Text("Dernière séance")
                        .foregroundStyle(Styles.secondaryColor)
                    
                    Spacer(minLength: Styles.inlineSpacing)
                    
                    Text(lastActivity)
                        .foregroundStyle(Styles.primaryColor)
                        .lineLimit(1)
                    
                }
                .zakfitFont(Styles.captionFont)
                .accessibilityElement(children: .combine)
                
            }
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Styles.background, in: RoundedRectangle(cornerRadius: Styles.radius))
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let inlineSpacing = AppToken.Spacing.xs
    static let weekTopPadding = AppToken.Spacing.xs
    static let sessionsTopPadding = AppToken.Spacing.xs
    static let horizontalPadding = AppToken.Spacing.xl2
    static let verticalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    static let iconSize = AppToken.Size.iconMini
    static let dividerHeight = AppToken.Border.thin
    static let background = AppColor.Background.surface
    static let divider = AppColor.Border.divider
    static let barColor = AppColor.Activity.graphic
    static let figureFont = AppFont.Number.numberXL
    static let captionFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let sessionsColor = AppColor.Activity.text
    
}

#Preview {
    
    ActivitySummaryCard(minutes: "45", weekMinutes: "135 / 180 min", weekProgress: 0.75, sessions: "3 séances sur 4", lastActivity: "Course à pied · 18:30")
        .padding()
        .background(AppColor.Background.base)
    
}
