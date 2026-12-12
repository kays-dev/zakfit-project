// Anneau de progression (composant ProgressRing, taille M) : piste, arc aux bouts arrondis depuis le haut, disque central en verre avec la valeur et son unité.

import SwiftUI

struct ProgressRing: View {
    
    // Part remplie, de 0 à 1
    let progress: Double
    let value: String
    let unit: String
    var color: Color = AppColor.Food.graphic
    
    var body: some View {
        
        ZStack {
            
            Circle()
                .stroke(Styles.track, lineWidth: Styles.stroke)
            
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(color, style: StrokeStyle(lineWidth: Styles.stroke, lineCap: .round))
                .rotationEffect(.degrees(-90))
            
            // Disque en verre : flou, voile, contour fin, reflet d'1 pt en haut
            VStack(spacing: Styles.spacing) {
                
                Text(value)
                    .zakfitFont(Styles.valueFont)
                    .foregroundStyle(Styles.valueColor)
                
                Text(unit)
                    .zakfitFont(Styles.unitFont)
                    .foregroundStyle(Styles.unitColor)
                
            }
            .frame(width: Styles.disc, height: Styles.disc)
            .background {
                
                Circle()
                    .fill(.ultraThinMaterial)
                    .overlay(Circle().fill(Styles.discFill.shadow(.inner(color: Styles.shine, radius: 0, x: 0, y: Styles.shineOffset))))
                    .overlay(Circle().stroke(Styles.discStroke, lineWidth: Styles.discStrokeWidth))
                
            }
            
        }
        .padding(Styles.stroke / 2)
        .frame(width: Styles.size, height: Styles.size)
        .animation(.easeOut(duration: Styles.animationDuration), value: progress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(unit)")
        
    }
    
}

fileprivate struct Styles {
    
    static let size = AppToken.Size.ringM
    static let disc = AppToken.Size.ringMDisc
    static let stroke = AppToken.Size.ringStroke
    static let spacing = AppToken.Spacing.none
    static let track = AppColor.Field.track
    static let discFill = AppColor.Glass.discFill
    static let discStroke = AppColor.Glass.discStroke
    static let discStrokeWidth = AppToken.Border.thin / 2
    static let shine = AppColor.Glass.shine
    static let shineOffset = AppToken.Border.thin
    static let valueFont = AppFont.Number.ringM
    static let valueColor = AppColor.Text.primary
    static let unitFont = AppFont.Text.caption
    static let unitColor = AppColor.Text.secondary
    static let animationDuration = AppToken.Animation.base
    
}

#Preview {
    
    ProgressRing(progress: 0.7, value: "161", unit: "kcal")
        .padding()
        .background(AppColor.Background.surface)
    
}
