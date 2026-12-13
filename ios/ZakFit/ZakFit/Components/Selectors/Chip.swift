// Puce de choix (composant Chip, types Neutre et Aliment) : icône facultative et libellé ; choisie, elle est en verre (flou, contour fin, reflet en haut) comme dans Figma.

import SwiftUI

struct Chip: View {
    
    // Types du composant Figma : Neutre (onglets, filtres), Aliment (repas de la fiche, verre vert)
    enum Tone {
        
        case neutral
        case food
        
    }
    
    let title: String
    var icon: AppImage.Icon?
    let isSelected: Bool
    var tone: Tone = .neutral
    let onTap: () -> Void
    
    @ScaledMetric(relativeTo: .footnote) private var iconSize = AppToken.Size.iconSmall
    
    var body: some View {
        
        Button(action: onTap) {
            
            HStack(spacing: Styles.spacing) {
                
                if let icon {
                    
                    icon.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: iconSize, height: iconSize)
                        .accessibilityHidden(true)
                    
                }
                
                Text(title)
                    .zakfitFont(isSelected ? Styles.selectedFont : Styles.font)
                
            }
            .foregroundStyle(isSelected ? selectedText : Styles.text)
            .padding(.horizontal, Styles.horizontalPadding)
            .padding(.vertical, Styles.verticalPadding)
            .background {
                
                if isSelected {
                    
                    // Verre : flou de l'arrière-plan, voile clair, reflet intérieur d'1 pt en haut, contour de 0,5
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .overlay(Capsule().fill(selectedFill.shadow(.inner(color: Styles.selectedHighlight, radius: 0, x: 0, y: Styles.highlightOffset))))
                        .overlay(Capsule().stroke(selectedStroke, lineWidth: Styles.strokeWidth))
                    
                } else {
                    
                    Capsule().fill(Styles.fill)
                    
                }
                
            }
            
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        
    }
    
    // Couleurs de la puce choisie selon le type
    private var selectedText: Color {
        
        tone == .food ? Styles.foodSelectedText : Styles.selectedText
        
    }
    
    private var selectedFill: Color {
        
        tone == .food ? Styles.foodSelectedFill : Styles.selectedFill
        
    }
    
    private var selectedStroke: Color {
        
        tone == .food ? Styles.foodSelectedStroke : Styles.selectedStroke
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs2
    static let horizontalPadding = AppToken.Spacing.l
    static let verticalPadding = AppToken.Spacing.xs2
    static let font = AppFont.Text.footnote
    static let selectedFont = AppFont.Text.subhead
    static let text = AppColor.Text.secondary
    static let selectedText = AppColor.Selection.chipOnText
    static let fill = AppColor.Background.raised
    static let selectedFill = AppColor.Selection.chipOnFill
    static let selectedStroke = AppColor.Selection.chipOnStroke
    static let selectedHighlight = AppColor.Selection.chipOnHighlight
    static let highlightOffset = AppToken.Border.thin
    static let strokeWidth = AppToken.Border.thin / 2
    // Type Aliment : verre vert
    static let foodSelectedText = AppColor.Food.softText
    static let foodSelectedFill = AppColor.Food.chipFill
    static let foodSelectedStroke = AppColor.Food.chipStroke
    
}

#Preview {
    
    HStack {
        
        Chip(title: "Automatique", isSelected: true) { }
        Chip(title: "Manuel", isSelected: false) { }
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
