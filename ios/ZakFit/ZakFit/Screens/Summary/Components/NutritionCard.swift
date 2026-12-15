// Carte « Nutrition » du Résumé : protéines, glucides et lipides du jour en tubes, face aux cibles de l'objectif.

import SwiftUI

struct NutritionCard: View {
    
    let macros: [DayMacro]
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            SummaryCardHeader(icon: .salad, title: "Nutrition", tone: .food)
            
            ForEach(macros) { macro in
                
                MacroBar(title: macro.title, progress: macro.progress, value: macro.text, layout: .normal)
                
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
    static let horizontalPadding = AppToken.Spacing.xl2
    static let verticalPadding = AppToken.Spacing.l
    static let radius = AppToken.Radius.card
    static let background = AppColor.Background.surface
    
}

#Preview {
    
    NutritionCard(macros: [DayMacro(title: "Protéines", grams: 56, goal: 130), DayMacro(title: "Glucides", grams: 139, goal: 200), DayMacro(title: "Lipides", grams: 18, goal: 60)])
        .padding()
        .background(AppColor.Background.base)
    
}
