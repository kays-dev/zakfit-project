// Anneau des séances par type (SessionsByTypeChart) : une part violette par type, du plus long au plus court (de moins en moins opaque), minutes et séances au centre, légende à droite.

import Charts
import SwiftUI

struct SessionsDonut: View {
    
    let slices: [TypeSlice]
    let minutes: String
    let sessions: String
    
    @ScaledMetric(relativeTo: .body) private var size = AppToken.Size.donut
    @ScaledMetric(relativeTo: .caption) private var legendDot = AppToken.Size.legendDot
    
    var body: some View {
        
        HStack(spacing: Styles.spacing) {
            
            Chart(Array(slices.enumerated()), id: \.element.id) { index, slice in
                
                SectorMark(angle: .value("Minutes", slice.minutes), innerRadius: .ratio(Styles.innerRatio), angularInset: Styles.inset)
                    .foregroundStyle(Styles.color.opacity(Self.opacity(at: index)))
                    // Lu une seule fois, dans la légende
                    .accessibilityHidden(true)
                    
            }
            .chartBackground { _ in
                
                VStack(spacing: Styles.none) {
                    
                    Text(minutes)
                        .zakfitFont(Styles.figureFont)
                        .foregroundStyle(Styles.primaryColor)
                        
                    Text(sessions)
                        .zakfitFont(Styles.captionFont)
                        .foregroundStyle(Styles.secondaryColor)
                        
                }
                .accessibilityElement(children: .combine)
                
            }
            .frame(width: size, height: size)
            
            VStack(alignment: .leading, spacing: Styles.rowSpacing) {
                
                ForEach(Array(slices.enumerated()), id: \.element.id) { index, slice in
                    
                    HStack(spacing: Styles.dotSpacing) {
                        
                        Circle()
                            .fill(Styles.color.opacity(Self.opacity(at: index)))
                            .frame(width: legendDot, height: legendDot)
                            
                        Text(slice.title)
                            .zakfitFont(Styles.legendFont)
                            .foregroundStyle(Styles.primaryColor)
                            .lineLimit(1)
                            .minimumScaleFactor(Styles.minimumScale)
                            
                        Spacer(minLength: Styles.dotSpacing)
                        
                        Text("\(slice.minutes) min")
                            .zakfitFont(Styles.legendFont)
                            .foregroundStyle(Styles.secondaryColor)
                            
                    }
                    .accessibilityElement(children: .combine)
                    
                }
                
            }
            .frame(maxWidth: .infinity)
            
        }
        
    }
    
    // Teinte d'une part, de la plus longue à la plus courte : pleine, 75 %, 50 %, 30 % (4 parts au plus, « Autres » compris)
    private static func opacity(at index: Int) -> Double {
        
        switch index {
            
        case 0 : 1
        case 1 : AppToken.Opacity.slice2
        case 2 : AppToken.Opacity.slice3
        default : AppToken.Opacity.slice4
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let none = AppToken.Spacing.none
    static let spacing = AppToken.Spacing.l
    static let rowSpacing = AppToken.Spacing.s
    static let dotSpacing = AppToken.Spacing.xs
    // Anneau de 140 pt, trou de 72 % (maquette)
    static let innerRatio = 0.72
    static let inset = AppToken.Scale.primitiveOneAndHalf
    // Réglage du texte (calcul, pas du design) : un nom de sport long rétrécit un peu plutôt que d'être coupé
    static let minimumScale = 0.8
    static let color = AppColor.Activity.graphic
    static let figureFont = AppFont.Number.numberM
    static let captionFont = AppFont.Text.caption
    static let legendFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    
}

#Preview {
    
    SessionsDonut(slices: [TypeSlice(name: "strength_training", title: "Musculation", minutes: 60, sessions: 1), TypeSlice(name: "running", title: "Course à pied", minutes: 45, sessions: 1), TypeSlice(name: "yoga", title: "Yoga", minutes: 30, sessions: 1)], minutes: "135 min", sessions: "3 séances")
        .padding()
        .background(AppColor.Background.surface)
        
}
