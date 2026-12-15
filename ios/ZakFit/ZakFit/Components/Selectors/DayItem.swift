// Jour du calendrier (composant DayItem) : numéro Doto, points repas (vert) et activité (violet) ; choisi = cercle orange, aujourd'hui = chiffre orange.
// Dans la bande des jours du Résumé (initiale du jour) : contour fin, jour choisi en verre (maquette).

import SwiftUI

struct DayItem: View {
    
    let day: CalendarDay
    let onTap: () -> Void
    
    @ScaledMetric(relativeTo: .body) private var width = AppToken.Size.dayItem
    @ScaledMetric(relativeTo: .body) private var dot = AppToken.Size.dayDot
    @ScaledMetric(relativeTo: .body) private var stripWidth = AppToken.Size.dayStripItem
    
    var body: some View {
        
        Button(action: onTap) {
            
            VStack(spacing: Styles.spacing) {
                
                if let letter = day.letter {
                    
                    Text(letter)
                        .zakfitFont(Styles.letterFont)
                        .foregroundStyle(day.isSelected ? Styles.selectedText : Styles.letterColor)
                    
                }
                
                Text("\(day.number)")
                    .zakfitFont(Styles.font)
                    .foregroundStyle(textColor)
                    // L'espacement de Doto s'ajoute après le dernier chiffre : 2 pt vers la droite pour le recentrer dans le rond
                    .offset(x: Styles.numberOffset)
                
                // Points sous le chiffre (place gardée sans point, pour aligner les cases)
                HStack(spacing: Styles.dotSpacing) {
                    
                    if day.hasMeals { Circle().fill(Styles.mealDot).frame(width: dot, height: dot) }
                    if day.hasActivity { Circle().fill(Styles.activityDot).frame(width: dot, height: dot) }
                    
                }
                .frame(height: dot)
                
            }
            .padding(.vertical, Styles.verticalPadding)
            .frame(width: day.letter == nil ? width : stripWidth)
            .background { background }
            .contentShape(Capsule())
            
        }
        .buttonStyle(.plain)
        .disabled(day.isDisabled)
        .accessibilityLabel(day.accessibilityLabel)
        .accessibilityAddTraits(day.isSelected ? .isSelected : [])
        
    }
    
    private var textColor: Color {
        
        if day.isDisabled { return Styles.disabledText }
        if day.letter != nil && day.isSelected { return Styles.selectedText }
        
        return day.isToday ? Styles.todayText : Styles.text
        
    }
    
    // Cercle orange pour le jour choisi seulement (aujourd'hui se lit à son chiffre orange)
    @ViewBuilder private var background: some View {
        
        if day.letter != nil {
            
            // Bande des jours : verre pour le jour choisi, contour fin sinon
            if day.isSelected {
                
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(Capsule().fill(Styles.selectedFill.shadow(.inner(color: Styles.selectedHighlight, radius: 0, x: 0, y: Styles.highlightOffset))))
                    .overlay(Capsule().stroke(Styles.selectedGlassStroke, lineWidth: Styles.glassStrokeWidth))
                
            } else {
                
                Capsule().stroke(Styles.stripStroke, lineWidth: Styles.stripStrokeWidth)
                
            }
            
        } else if day.isSelected {
            
            Capsule().stroke(Styles.selectedStroke, lineWidth: Styles.selectedWidth)
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs3
    static let dotSpacing = AppToken.Spacing.xs3
    static let verticalPadding = AppToken.Spacing.xs
    static let font = AppFont.Number.numberM
    static let numberOffset = AppToken.Scale.primitive2
    static let text = AppColor.Text.primary
    static let disabledText = AppColor.Text.disabled
    static let todayText = AppColor.Accent.text
    static let selectedStroke = AppColor.Accent.graphic
    static let selectedWidth = AppToken.Border.dayRing
    static let mealDot = AppColor.Food.dot
    // Bande des jours du Résumé
    static let letterFont = AppFont.Text.caption
    static let letterColor = AppColor.Text.secondary
    static let selectedText = AppColor.Selection.chipOnText
    static let selectedFill = AppColor.Selection.chipOnFill
    static let selectedHighlight = AppColor.Selection.chipOnHighlight
    static let selectedGlassStroke = AppColor.Selection.chipOnStroke
    static let highlightOffset = AppToken.Border.thin
    static let glassStrokeWidth = AppToken.Border.thin / 2
    static let stripStroke = AppColor.Glass.discStroke
    static let stripStrokeWidth = AppToken.Border.thin
    static let activityDot = AppColor.Activity.dot
    
}

#Preview {
    
    HStack {
        
        DayItem(day: CalendarDay(date: Date(), number: 1, isSelected: true, isToday: false, isDisabled: false, hasMeals: true, hasActivity: true, accessibilityLabel: "1")) { }
        DayItem(day: CalendarDay(date: Date(), number: 2, isSelected: false, isToday: true, isDisabled: false, hasMeals: true, hasActivity: false, accessibilityLabel: "2")) { }
        DayItem(day: CalendarDay(date: Date(), number: 3, isSelected: false, isToday: false, isDisabled: false, hasMeals: false, hasActivity: false, accessibilityLabel: "3")) { }
        DayItem(day: CalendarDay(date: Date(), number: 14, isSelected: false, isToday: false, isDisabled: true, hasMeals: false, hasActivity: false, accessibilityLabel: "14")) { }
        DayItem(day: CalendarDay(date: Date(), number: 11, isSelected: true, isToday: true, isDisabled: false, hasMeals: true, hasActivity: false, accessibilityLabel: "11", letter: "J")) { }
        DayItem(day: CalendarDay(date: Date(), number: 12, isSelected: false, isToday: false, isDisabled: false, hasMeals: false, hasActivity: true, accessibilityLabel: "12", letter: "V")) { }
        
    }
    .padding()
    .background(AppColor.Background.raised)
    
}
