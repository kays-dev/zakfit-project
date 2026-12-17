// Carte d'un graphique de l'Historique (CalorieLineChart, AverageMacrosCard, ActivityBarChart, BurnedCaloriesChart, SessionsByTypeChart, MealCaloriesChart) : pastille et titre, contenu, légende (LegendItem) et texte à sa droite.

import SwiftUI

// Élément de la légende : pastille de la couleur de la série, ou trait pointillé de l'objectif
struct ChartLegendItem: Identifiable {
    
    enum Kind {
        
        case series(Color)
        case goal
            
    }
    
    let title: String
    let kind: Kind
    
    var id: String { title }
    
}

struct HistoryChartCard<Content: View>: View {
    
    let icon: AppImage.Icon
    let title: String
    var tone: IconChip.Tone = .food
    var legend: [ChartLegendItem] = []
    // À droite de la légende : « Total 1640 / 2000 kcal »
    var legendDetail: String? = nil
    @ViewBuilder let content: Content
    
    @ScaledMetric(relativeTo: .caption) private var legendMark = AppToken.Size.legendDot
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            SummaryCardHeader(icon: icon, title: title, tone: tone)
            
            content
            
            if !legend.isEmpty || legendDetail != nil {
                
                HStack(spacing: Styles.legendSpacing) {
                    
                    ForEach(legend) { item in
                        
                        HStack(spacing: Styles.legendItemSpacing) {
                            
                            switch item.kind {
                                
                            case .series(let color) :
                                RoundedRectangle(cornerRadius: Styles.markRadius)
                                    .fill(color)
                                    .frame(width: legendMark, height: legendMark)
                                    
                            case .goal :
                                Path { path in
                                    
                                    path.move(to: .zero)
                                    path.addLine(to: CGPoint(x: Styles.goalMarkWidth, y: 0))
                                    
                                }
                                .stroke(Styles.goalColor, style: StrokeStyle(lineWidth: Styles.goalLineWidth, dash: Styles.dash))
                                .frame(width: Styles.goalMarkWidth, height: Styles.goalLineWidth)
                                
                            }
                            
                            Text(item.title)
                                .zakfitFont(Styles.legendFont)
                                .foregroundStyle(Styles.legendColor)
                                
                        }
                        
                    }
                    
                    if let legendDetail {
                        
                        Spacer(minLength: Styles.legendSpacing)
                        
                        Text(legendDetail)
                            .zakfitFont(Styles.legendFont)
                            .foregroundStyle(Styles.legendColor)
                            
                    }
                    
                }
                .accessibilityElement(children: .combine)
                
            }
            
        }
        .padding(.horizontal, Styles.horizontalPadding)
        .padding(.vertical, Styles.verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Styles.background, in: RoundedRectangle(cornerRadius: Styles.radius))
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let legendSpacing = AppToken.Spacing.l
    static let legendItemSpacing = AppToken.Spacing.xs
    static let horizontalPadding = AppToken.Spacing.xl2
    static let verticalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    static let markRadius = AppToken.Scale.primitive4
    // Trait de l'objectif : 14 pt, pointillés 4 / 4 de 1,5 pt (maquette)
    static let goalMarkWidth = AppToken.Scale.primitive14
    static let goalLineWidth = AppToken.Border.goalLine
    static let dash = [AppToken.Scale.primitive4, AppToken.Scale.primitive4]
    static let background = AppColor.Background.surface
    static let legendFont = AppFont.Text.caption
    static let legendColor = AppColor.Text.secondary
    static let goalColor = AppColor.Text.tertiary
    
}

#Preview {
    
    HistoryChartCard(icon: .utensils, title: "Calories consommées", legend: [ChartLegendItem(title: "consommées", kind: .series(AppColor.Food.graphic)), ChartLegendItem(title: "objectif", kind: .goal)]) {
        
        Color.clear.frame(height: 140)
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
