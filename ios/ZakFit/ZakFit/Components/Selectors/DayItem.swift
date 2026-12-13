// Jour du calendrier (composant DayItem) : numéro Doto, points repas (vert) et activité (violet) ; choisi = verre, aujourd'hui = cercle orange.

import SwiftUI

struct DayItem: View {
    
    let day: CalendarDay
    let onTap: () -> Void
    
    @ScaledMetric(relativeTo: .body) private var width = AppToken.Size.dayItem
    @ScaledMetric(relativeTo: .body) private var dot = AppToken.Size.dayDot
    
    var body: some View {
        
        Button(action: onTap) {
            
            VStack(spacing: Styles.spacing) {
                
                Text("\(day.number)")
                    .zakfitFont(Styles.font)
                    .foregroundStyle(textColor)
                
                // Points sous le chiffre (place gardée sans point, pour aligner les cases)
                HStack(spacing: Styles.dotSpacing) {
                    
                    if day.hasMeals { Circle().fill(Styles.mealDot).frame(width: dot, height: dot) }
                    if day.hasActivity { Circle().fill(Styles.activityDot).frame(width: dot, height: dot) }
                    
                }
                .frame(height: dot)
                
            }
            .padding(.vertical, Styles.verticalPadding)
            .frame(width: width)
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
        
        return day.isSelected ? Styles.selectedText : Styles.text
        
    }
    
    // Verre pour le jour choisi, cercle orange pour aujourd'hui, contour fin sinon
    @ViewBuilder private var background: some View {
        
        if day.isSelected {
            
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(Capsule().fill(Styles.selectedFill.shadow(.inner(color: Styles.selectedHighlight, radius: 0, x: 0, y: Styles.highlightOffset))))
                .overlay(Capsule().stroke(day.isToday ? Styles.today : Styles.selectedStroke, lineWidth: day.isToday ? Styles.todayWidth : Styles.thinWidth))
            
        } else {
            
            Capsule().stroke(day.isToday ? Styles.today : Styles.stroke, lineWidth: day.isToday ? Styles.todayWidth : Styles.strokeWidth)
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs3
    static let dotSpacing = AppToken.Spacing.xs3
    static let verticalPadding = AppToken.Spacing.xs
    static let font = AppFont.Number.numberM
    static let text = AppColor.Text.primary
    static let disabledText = AppColor.Text.disabled
    static let selectedText = AppColor.Selection.chipOnText
    static let selectedFill = AppColor.Selection.chipOnFill
    static let selectedStroke = AppColor.Selection.chipOnStroke
    static let selectedHighlight = AppColor.Selection.chipOnHighlight
    static let highlightOffset = AppToken.Border.thin
    static let stroke = AppColor.Glass.discStroke
    static let strokeWidth = AppToken.Border.thin
    static let thinWidth = AppToken.Border.hairline
    static let today = AppColor.Accent.graphic
    static let todayWidth = AppToken.Border.today
    static let mealDot = AppColor.Food.dot
    static let activityDot = AppColor.Activity.dot
    
}

#Preview {
    
    HStack {
        
        DayItem(day: CalendarDay(date: Date(), number: 1, isSelected: true, isToday: false, isDisabled: false, hasMeals: true, hasActivity: true, accessibilityLabel: "1")) { }
        DayItem(day: CalendarDay(date: Date(), number: 2, isSelected: false, isToday: true, isDisabled: false, hasMeals: true, hasActivity: false, accessibilityLabel: "2")) { }
        DayItem(day: CalendarDay(date: Date(), number: 3, isSelected: false, isToday: false, isDisabled: false, hasMeals: false, hasActivity: false, accessibilityLabel: "3")) { }
        DayItem(day: CalendarDay(date: Date(), number: 14, isSelected: false, isToday: false, isDisabled: true, hasMeals: false, hasActivity: false, accessibilityLabel: "14")) { }
        
    }
    .padding()
    .background(AppColor.Background.raised)
    
}
