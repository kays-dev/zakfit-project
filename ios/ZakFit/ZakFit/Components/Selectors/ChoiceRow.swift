// Ligne de choix unique (niveau d'activité, régime, objectif) : libellé, précision facultative, rond de sélection.

import SwiftUI

struct ChoiceRow: View {
    
    let title: String
    var subtitle: String?
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        
        Button(action: onTap) {
            
            HStack(spacing: Styles.spacing) {
                
                VStack(alignment: .leading, spacing: Styles.textSpacing) {
                    
                    Text(title)
                        .zakfitFont(Styles.titleFont)
                        .foregroundStyle(Styles.titleColor)
                    
                    if let subtitle {
                        
                        Text(subtitle)
                            .zakfitFont(Styles.subtitleFont)
                            .foregroundStyle(Styles.subtitleColor)
                        
                    }
                    
                }
                
                Spacer()
                
                Circle()
                    .strokeBorder(isSelected ? Styles.selectedColor : Styles.radioColor, lineWidth: isSelected ? Styles.selectedRing : AppToken.Border.thin)
                    .frame(width: Styles.radio, height: Styles.radio)
                
            }
            .padding(.horizontal, Styles.horizontalPadding)
            .padding(.vertical, Styles.verticalPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Styles.fill, in: RoundedRectangle(cornerRadius: Styles.radius))
            .overlay(RoundedRectangle(cornerRadius: Styles.radius).stroke(isSelected ? Styles.selectedColor : .clear, lineWidth: Styles.selectedBorder))
            .contentShape(RoundedRectangle(cornerRadius: Styles.radius))
            
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let textSpacing = AppToken.Spacing.xs3
    static let horizontalPadding = AppToken.Spacing.l
    static let verticalPadding = AppToken.Spacing.m
    static let radius = AppToken.Radius.m
    static let titleFont = AppFont.Text.body
    static let titleColor = AppColor.Text.primary
    static let subtitleFont = AppFont.Text.caption
    static let subtitleColor = AppColor.Text.secondary
    static let fill = AppColor.Background.surface
    static let radioColor = AppColor.Text.tertiary
    static let selectedColor = AppColor.Text.primary
    static let radio = AppToken.Size.iconSmall
    static let selectedRing = AppToken.Scale.primitive4 + AppToken.Border.thin
    static let selectedBorder = AppToken.Border.medium
    
}

#Preview {
    
    VStack {
        
        ChoiceRow(title: "Modérée", subtitle: "3 à 5 séances par semaine", isSelected: true) { }
        ChoiceRow(title: "Active", subtitle: "6 à 7 séances par semaine", isSelected: false) { }
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
