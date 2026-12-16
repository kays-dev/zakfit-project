// Sélecteur à segments (composant SegmentedControl) : capsule surélevée, segment choisi en verre sombre ; ex. Jour / Semaine / Mois ; sans segment choisi (état « Aucune »).

import SwiftUI

struct SegmentedControl<Option: Identifiable & Hashable>: View {
    
    let options: [Option]
    // nil : aucun segment choisi (Historique, quand une plage ou un jour est choisi)
    let selection: Option?
    let title: (Option) -> String
    let onSelect: (Option) -> Void
    
    @Namespace private var namespace
    
    var body: some View {
        
        HStack(spacing: Styles.none) {
            
            ForEach(options) { option in
                
                let isSelected = option == selection
                
                Button { onSelect(option) } label: {
                    
                    Text(title(option))
                        .zakfitFont(isSelected ? Styles.selectedFont : Styles.font)
                        .foregroundStyle(isSelected ? Styles.selectedText : Styles.text)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Styles.verticalPadding)
                        .padding(.horizontal, Styles.horizontalPadding)
                        .background {
                            
                            if isSelected {
                                
                                // Verre : flou, voile sombre, reflet d'1 pt en haut, contour de 0,5 ; glisse d'un segment à l'autre
                                Capsule()
                                    .fill(.ultraThinMaterial)
                                    .overlay(Capsule().fill(Styles.selectedFill.shadow(.inner(color: Styles.shine, radius: 0, x: 0, y: Styles.shineOffset))))
                                    .overlay(Capsule().stroke(Styles.selectedStroke, lineWidth: Styles.strokeWidth))
                                    .matchedGeometryEffect(id: "segment", in: namespace)
                                
                            }
                            
                        }
                        .contentShape(Capsule())
                    
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                
            }
            
        }
        .padding(Styles.padding)
        .background(Styles.background, in: Capsule())
        .animation(.easeOut(duration: Styles.animationDuration), value: selection)
        
    }
    
}

fileprivate struct Styles {
    
    static let none = AppToken.Spacing.none
    static let padding = AppToken.Spacing.xs3
    static let verticalPadding = AppToken.Spacing.xs
    static let horizontalPadding = AppToken.Spacing.l
    static let strokeWidth = AppToken.Border.thin / 2
    static let shineOffset = AppToken.Border.thin
    static let font = AppFont.Text.footnote
    static let selectedFont = AppFont.Text.subhead
    static let text = AppColor.Text.secondary
    static let selectedText = AppColor.Text.primary
    static let background = AppColor.Background.raised
    static let selectedFill = AppColor.Selection.segOnFill
    static let selectedStroke = AppColor.Selection.segOnStroke
    static let shine = AppColor.Glass.shine
    static let animationDuration = AppToken.Animation.base
    
}

#Preview {
    
    SegmentedControl(options: ActivityPeriod.allCases, selection: .week, title: \.title) { _ in }
        .padding()
        .background(AppColor.Background.surface)
    
}
