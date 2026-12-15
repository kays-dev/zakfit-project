// Anneau de progression (composant ProgressRing, tailles M et L) : piste, arc aux bouts arrondis depuis le haut, disque central en verre avec la valeur et son unité.

import SwiftUI

struct ProgressRing: View {
    
    // M : fiche d'un aliment ; L : résumé du jour (écran Repas)
    enum Size {
        
        case medium
        case large
        
    }
    
    // Part remplie, de 0 à 1 (jusqu'à 2 avec overflowColor : le tour en plus)
    let progress: Double
    let value: String
    // Une ou deux lignes sous le chiffre (« kcal », « kcal restantes\nsur 1920 »)
    let unit: String
    var color: Color = AppColor.Food.graphic
    var size: Size = .medium
    // Couleur de la part au-delà de 1 (objectif dépassé) ; nil : l'arc s'arrête au tour complet
    var overflowColor: Color?
    
    var body: some View {
        
        ZStack {
            
            Circle()
                .stroke(Styles.track, lineWidth: Styles.stroke)
            
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(color, style: StrokeStyle(lineWidth: Styles.stroke, lineCap: .round))
                .rotationEffect(.degrees(-90))
            
            // Dépassement : la part en plus repart du haut, par-dessus le tour complet
            if let overflowColor, progress > 1 {
                
                Circle()
                    .trim(from: 0, to: min(progress - 1, 1))
                    .stroke(overflowColor, style: StrokeStyle(lineWidth: Styles.stroke, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                
            }
            
            // Disque en verre : flou, voile, contour fin, reflet d'1 pt en haut
            VStack(spacing: Styles.spacing) {
                
                Text(value)
                    // Le tiret (sans objectif) en police du texte : en Doto il se lit « ----- »
                    .zakfitFont(value == "—" ? Styles.missingFont : size == .large ? Styles.largeValueFont : Styles.valueFont)
                    .foregroundStyle(Styles.valueColor)
                
                // Sans unité (« 45% » du Résumé) : le chiffre seul
                if !unit.isEmpty {
                
                    Text(unit)
                        .zakfitFont(Styles.unitFont)
                        .foregroundStyle(Styles.unitColor)
                        .multilineTextAlignment(.center)
                    
                }
                
            }
            .frame(width: discSize, height: discSize)
            .background {
                
                Circle()
                    .fill(.ultraThinMaterial)
                    .overlay(Circle().fill(Styles.discFill.shadow(.inner(color: Styles.shine, radius: 0, x: 0, y: Styles.shineOffset))))
                    .overlay(Circle().stroke(Styles.discStroke, lineWidth: Styles.discStrokeWidth))
                
            }
            
        }
        .padding(Styles.stroke / 2)
        .frame(width: ringSize, height: ringSize)
        .animation(.easeOut(duration: Styles.animationDuration), value: progress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(unit)")
        
    }
    
    private var ringSize: CGFloat {
        
        size == .large ? Styles.largeSize : Styles.size
        
    }
    
    private var discSize: CGFloat {
        
        size == .large ? Styles.largeDisc : Styles.disc
        
    }
    
}

fileprivate struct Styles {
    
    static let size = AppToken.Size.ringM
    static let disc = AppToken.Size.ringMDisc
    static let largeSize = AppToken.Size.ringL
    static let largeDisc = AppToken.Size.ringLDisc
    static let stroke = AppToken.Size.ringStroke
    static let spacing = AppToken.Spacing.none
    static let track = AppColor.Field.track
    static let discFill = AppColor.Glass.discFill
    static let discStroke = AppColor.Glass.discStroke
    static let discStrokeWidth = AppToken.Border.thin / 2
    static let shine = AppColor.Glass.shine
    static let shineOffset = AppToken.Border.thin
    static let valueFont = AppFont.Number.ringM
    static let largeValueFont = AppFont.Number.ringL
    static let missingFont = AppFont.Text.body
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
