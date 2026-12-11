// Puce de choix (composant Chip, type Neutre) : icône facultative et libellé ; choisie, elle est en verre (flou, contour fin, reflet en haut) comme dans Figma.

import SwiftUI

struct Chip: View {
    
    let title: String
    var icon: AppImage.Icon?
    let isSelected: Bool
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
            .foregroundStyle(isSelected ? Styles.selectedText : Styles.text)
            .padding(.horizontal, Styles.horizontalPadding)
            .padding(.vertical, Styles.verticalPadding)
            .background {
                
                if isSelected {
                    
                    // Verre : flou de l'arrière-plan, voile clair, reflet intérieur d'1 pt en haut, contour de 0,5
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .overlay(Capsule().fill(Styles.selectedFill.shadow(.inner(color: Styles.selectedHighlight, radius: 0, x: 0, y: Styles.highlightOffset))))
                        .overlay(Capsule().stroke(Styles.selectedStroke, lineWidth: Styles.strokeWidth))
                    
                } else {
                    
                    Capsule().fill(Styles.fill)
                    
                }
                
            }
            
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        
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
    
}

#Preview {
    
    HStack {
        
        Chip(title: "Automatique", isSelected: true) { }
        Chip(title: "Manuel", isSelected: false) { }
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
