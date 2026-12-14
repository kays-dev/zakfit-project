// Carte de la semaine (composant ActivityWeekCard) : graphique « Activité par jour (min) » du lundi au dimanche, puis séances et minutes face aux objectifs.

import Charts
import SwiftUI

struct ActivityWeekCard: View {
    
    let bars: [WeekBar]
    let title: String
    let sessions: String
    let sessionsCaption: String
    let minutes: String
    let minutesCaption: String
    
    @ScaledMetric(relativeTo: .caption) private var chartHeight = AppToken.Size.weekChart
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            VStack(alignment: .leading, spacing: Styles.innerSpacing) {
                
                Text("Activité par jour (min)")
                    .zakfitFont(Styles.legendFont)
                    .foregroundStyle(Styles.secondaryColor)
                
                chart
                
            }
            
            Rectangle()
                .fill(Styles.divider)
                .frame(height: Styles.dividerHeight)
            
            VStack(alignment: .leading, spacing: Styles.innerSpacing) {
                
                Text(title)
                    .zakfitFont(Styles.legendFont)
                    .foregroundStyle(Styles.secondaryColor)
                    .accessibilityAddTraits(.isHeader)
                
                HStack(alignment: .top, spacing: Styles.columnSpacing) {
                    
                    figure(sessions, caption: sessionsCaption)
                    figure(minutes, caption: minutesCaption)
                    
                }
                
            }
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Styles.background, in: RoundedRectangle(cornerRadius: Styles.radius))
        
    }
    
    // Une barre par jour : minutes au-dessus, initiale dessous ; un jour sans séance garde un trait de 4 pt
    private var chart: some View {
        
        let peak = max(bars.map(\.minutes).max() ?? 0, 1)
        // Trait des jours vides : 4 pt sur les 80 pt de la plus haute barre (maquette)
        let track = Double(peak) * Styles.trackRatio
        
        return Chart(bars) { bar in
            
            BarMark(x: .value("Jour", bar.id), yStart: .value("Minutes", 0), yEnd: .value("Minutes", bar.minutes > 0 ? Double(bar.minutes) : track), width: .fixed(Styles.barWidth))
                .foregroundStyle(bar.minutes > 0 ? Styles.barColor : Styles.trackColor)
                .opacity(bar.minutes > 0 && !bar.isHighlighted ? Styles.pastOpacity : 1)
                .clipShape(RoundedRectangle(cornerRadius: Styles.barRadius))
                .annotation(position: .top, spacing: Styles.innerSpacing) {
                    
                    if bar.minutes > 0 {
                        
                        Text("\(bar.minutes)")
                            .zakfitFont(Styles.axisFont)
                            .foregroundStyle(bar.isHighlighted ? Styles.primaryColor : Styles.secondaryColor)
                        
                    }
                    
                }
                // Initiale sous sa barre, centrée (l'axe natif la décale vers la droite)
                .annotation(position: .bottom, alignment: .center, spacing: Styles.innerSpacing) {

                    Text(bar.letter)
                        .zakfitFont(Styles.axisFont)
                        .foregroundStyle(bar.isHighlighted ? Styles.primaryColor : Styles.secondaryColor)

                }
                .accessibilityLabel(bar.accessibilityLabel)

        }
        .chartXScale(domain: Styles.xDomain)
        .chartYScale(domain: 0...Double(peak) * Styles.headroom)
        .chartYAxis(.hidden)
        .chartXAxis(.hidden)
        .padding(.bottom, Styles.letterSpace)
        .frame(height: chartHeight)
        
    }
    
    // Grand chiffre Doto et sa légende
    private func figure(_ value: String, caption: String) -> some View {
        
        VStack(alignment: .leading, spacing: Styles.figureSpacing) {
            
            Text(value)
                .zakfitFont(Styles.figureFont)
                .foregroundStyle(Styles.primaryColor)
                .lineLimit(1)
                .minimumScaleFactor(Styles.minimumScale)
            
            Text(caption)
                .zakfitFont(Styles.captionFont)
                .foregroundStyle(Styles.secondaryColor)
            
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xl4
    static let innerSpacing = AppToken.Spacing.xs
    static let columnSpacing = AppToken.Spacing.xl
    static let figureSpacing = AppToken.Spacing.xs3
    static let horizontalPadding = AppToken.Spacing.xl2
    static let verticalPadding = AppToken.Spacing.xl
    static let radius = AppToken.Radius.card
    static let barWidth = AppToken.Scale.primitive24
    static let barRadius = AppToken.Radius.xs
    static let dividerHeight = AppToken.Border.thin
    // Place des initiales sous le graphique (axe masqué)
    static let letterSpace = AppToken.Spacing.xl
    // Barres passées à 60 % ; le jour choisi en plein (maquette)
    static let pastOpacity = AppToken.Opacity.past
    // Réglages du graphique (calcul, pas du design) : trait des jours vides, place des minutes au-dessus de la plus haute barre, sept jours centrés sur leur repère
    static let trackRatio = 0.05
    static let headroom = 1.3
    static let xDomain = -0.5...6.5
    static let minimumScale = 0.7
    static let background = AppColor.Background.surface
    static let divider = AppColor.Border.divider
    static let barColor = AppColor.Activity.graphic
    static let trackColor = AppColor.Field.track
    static let legendFont = AppFont.Text.subhead
    static let axisFont = AppFont.Text.caption
    static let figureFont = AppFont.Number.numberXL
    static let captionFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    
}

#Preview {
    
    ActivityWeekCard(bars: zip(["L", "M", "M", "J", "V", "S", "D"], [30, 60, 0, 45, 0, 0, 0]).enumerated().map { WeekBar(id: $0.offset, letter: $0.element.0, minutes: $0.element.1, isHighlighted: $0.offset == 3, accessibilityLabel: "") }, title: "Activité de la semaine", sessions: "3", sessionsCaption: "séances sur 4", minutes: "135", minutesCaption: "min effectuées sur 180")
        .padding()
        .background(AppColor.Background.base)
    
}
