// Calendrier du mois (composant MonthCalendar, sélection Jour) : en-tête (pastille, mois, flèches en verre), initiales des jours, cases DayItem, légende.
// Les jours d'une période choisie (modale « Choisir une période ») ont une bande violette douce derrière eux, ligne par ligne.

import SwiftUI

struct MonthCalendar: View {
    
    let title: String
    // Semaines du lundi au dimanche ; nil = case vide (hors du mois)
    let weeks: [[CalendarDay?]]
    let canGoBack: Bool
    let canGoNext: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onSelect: (Date) -> Void
    
    @ScaledMetric(relativeTo: .body) private var navSize = AppToken.Size.touchTarget
    @ScaledMetric(relativeTo: .body) private var navIcon = AppToken.Size.iconSmall
    @ScaledMetric(relativeTo: .body) private var dayWidth = AppToken.Size.dayItem
    @ScaledMetric(relativeTo: .caption) private var legendDot = AppToken.Size.legendDot
    
    private static let weekdays = ["L", "M", "M", "J", "V", "S", "D"]
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            header
            
            VStack(spacing: Styles.rowSpacing) {
                
                row(Self.weekdays) { letter in
                    
                    Text(letter)
                        .zakfitFont(Styles.weekdayFont)
                        .foregroundStyle(Styles.tertiaryColor)
                        .accessibilityHidden(true)
                    
                }
                
                ForEach(weeks.indices, id: \.self) { index in
                    
                    row(weeks[index]) { day in
                        
                        if let day {
                            
                            DayItem(day: day) { onSelect(day.date) }
                            
                        } else {
                            
                            Color.clear.frame(height: Styles.emptyHeight)
                            
                        }
                        
                    }
                    .background { periodBand(weeks[index]) }
                    
                }
                
            }
            
            legend
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .background(Styles.background, in: RoundedRectangle(cornerRadius: Styles.radius))
        
    }
    
    // Pastille calendrier, mois, flèches « précédent » et « suivant »
    private var header: some View {
        
        HStack(spacing: Styles.headerSpacing) {
            
            IconChip(icon: .calendar, tone: .neutral)
            
            Text(title)
                .zakfitFont(Styles.titleFont)
                .foregroundStyle(Styles.primaryColor)
                .accessibilityAddTraits(.isHeader)
            
            Spacer()
            
            navButton(.chevronLeft, label: "Mois précédent", isEnabled: canGoBack, action: onPrevious)
            navButton(.chevronRight, label: "Mois suivant", isEnabled: canGoNext, action: onNext)
            
        }
        
    }
    
    // Bouton rond de 44 en verre (verre natif d'iOS 26, sans la marge du style de bouton)
    private func navButton(_ icon: AppImage.Icon, label: String, isEnabled: Bool, action: @escaping () -> Void) -> some View {
        
        Button(action: action) {
            
            icon.image
                .resizable()
                .scaledToFit()
                .frame(width: navIcon, height: navIcon)
                .foregroundStyle(isEnabled ? Styles.primaryColor : Styles.disabledColor)
                .frame(width: navSize, height: navSize)
                .contentShape(Circle())
            
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: Circle())
        .disabled(!isEnabled)
        .accessibilityLabel(label)
        
    }
    
    // Bande de la période sur une semaine : du premier au dernier jour surligné de la ligne
    @ViewBuilder private func periodBand(_ week: [CalendarDay?]) -> some View {
        
        let indices = week.indices.filter { week[$0]?.isInPeriod == true }
        
        if let first = indices.first, let last = indices.last {
            
            GeometryReader { proxy in
                
                // Même répartition que row() : sept cases, six espaces égaux
                let step = dayWidth + (proxy.size.width - dayWidth * 7) / 6
                
                Capsule()
                    .fill(Styles.periodBand)
                    .frame(width: step * CGFloat(last - first) + dayWidth)
                    .offset(x: step * CGFloat(first))
                
            }
            .accessibilityHidden(true)
            
        }
        
    }
    
    // Sept colonnes de la largeur d'une case, réparties sur la carte
    private func row<Item, Cell: View>(_ items: [Item], @ViewBuilder cell: @escaping (Item) -> Cell) -> some View {
        
        HStack(spacing: Styles.none) {
            
            ForEach(items.indices, id: \.self) { index in
                
                cell(items[index])
                    .frame(width: dayWidth)
                
                if index < items.count - 1 { Spacer(minLength: Styles.none) }
                
            }
            
        }
        
    }
    
    // Légende : repas saisis, activité, aujourd'hui (écrit en orange, comme son chiffre)
    private var legend: some View {
        
        HStack(spacing: Styles.legendSpacing) {
            
            legendItem("repas saisis") { Circle().fill(Styles.mealDot) }
            legendItem("activité") { Circle().fill(Styles.activityDot) }
            
            Text("aujourd'hui")
                .zakfitFont(Styles.legendFont)
                .foregroundStyle(Styles.todayText)
            
        }
        .accessibilityElement(children: .combine)
        
    }
    
    private func legendItem(_ title: String, @ViewBuilder mark: () -> some View) -> some View {
        
        HStack(spacing: Styles.legendItemSpacing) {
            
            mark().frame(width: legendDot, height: legendDot)
            
            Text(title)
                .zakfitFont(Styles.legendFont)
                .foregroundStyle(Styles.secondaryColor)
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let none = AppToken.Spacing.none
    static let spacing = AppToken.Spacing.s
    static let rowSpacing = AppToken.Spacing.xs3
    static let headerSpacing = AppToken.Spacing.xs
    static let legendSpacing = AppToken.Spacing.l
    static let legendItemSpacing = AppToken.Spacing.xs
    static let horizontalPadding = AppToken.Spacing.xl3
    static let verticalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    // Case vide : hauteur d'une case (chiffre + points + marges)
    static let emptyHeight = AppToken.Size.touchTarget
    static let background = AppColor.Background.raised
    static let titleFont = AppFont.Title.title2
    static let weekdayFont = AppFont.Text.axis
    static let legendFont = AppFont.Text.caption
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let tertiaryColor = AppColor.Text.tertiary
    static let disabledColor = AppColor.Text.disabled
    static let mealDot = AppColor.Food.dot
    static let activityDot = AppColor.Activity.dot
    static let todayText = AppColor.Accent.text
    static let periodBand = AppColor.Activity.softFill
    
}

#Preview {
    
    let calendar = Calendar.current
    let start = calendar.dateInterval(of: .month, for: Date())!.start
    let days = (0..<28).map { offset -> CalendarDay? in
        
        let date = calendar.date(byAdding: .day, value: offset, to: start)!
        return CalendarDay(date: date, number: offset + 1, isSelected: offset == 0, isToday: offset == 1, isDisabled: offset > 12, hasMeals: offset < 2, hasActivity: offset == 0, accessibilityLabel: "\(offset + 1)")
        
    }
    
    MonthCalendar(title: "Décembre", weeks: stride(from: 0, to: 28, by: 7).map { Array(days[$0..<$0 + 7]) }, canGoBack: true, canGoNext: false, onPrevious: { }, onNext: { }, onSelect: { _ in })
        .padding()
        .background(AppColor.Background.surface)
    
}
