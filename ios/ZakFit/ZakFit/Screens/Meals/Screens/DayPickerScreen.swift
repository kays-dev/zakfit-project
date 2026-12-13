// Choisir un jour (modale .sheet depuis le bouton calendrier de l'écran Repas) : calendrier du mois, aperçu du jour touché, « Aujourd'hui » et « Voir ce jour ».

import SwiftUI

struct DayPickerScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: DayPickerViewModel
    
    // Jour choisi : l'écran Repas l'affiche
    let onSelect: (Date) -> Void
    
    init(day: Date, mealService: any MealServicing, onSelect: @escaping (Date) -> Void) {
        
        _viewModel = State(initialValue: DayPickerViewModel(service: mealService, day: day))
        self.onSelect = onSelect
        
    }
    
    var body: some View {
        
        NavigationStack {
            
            ScrollView(.vertical, showsIndicators: false) {
                
                VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                    
                    MonthCalendar(title: viewModel.monthTitle, weeks: viewModel.weeks, canGoBack: true, canGoNext: viewModel.canGoNext, onPrevious: {
                        
                        Task { await viewModel.showMonth(offset: -1) }
                        
                    }, onNext: {
                        
                        Task { await viewModel.showMonth(offset: 1) }
                        
                    }, onSelect: { date in
                        
                        Task { await viewModel.select(date) }
                        
                    })
                    
                    preview
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.bottom, Styles.padding)
                
            }
            .background { Styles.background.ignoresSafeArea() }
            .safeAreaInset(edge: .bottom) {
                
                // « Aujourd'hui » à gauche, « Voir ce jour » à droite (maquette)
                HStack(spacing: Styles.innerSpacing) {
                    
                    AppButton(title: "Aujourd'hui", style: .secondary) { choose(viewModel.today) }
                    
                    AppButton(title: "Voir ce jour") { choose(viewModel.selectedDay) }
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.bottom, Styles.buttonPadding)
                
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                
                ToolbarItem(placement: .topBarLeading) {
                    
                    Text("Choisir un jour")
                        .zakfitFont(Styles.titleFont)
                        .foregroundStyle(Styles.primaryColor)
                        .fixedSize()
                        .accessibilityAddTraits(.isHeader)
                    
                }
                .sharedBackgroundVisibility(.hidden)
                
                // Fermeture native (croix système, verre d'iOS 26)
                ToolbarItem(placement: .topBarTrailing) {
                    
                    Button(role: .close) { dismiss() }
                        .accessibilityLabel("Fermer")
                        .tint(Styles.toolbarButtonColor)
                    
                }
                
            }
            
        }
        .task { await viewModel.load() }
        
    }
    
    // Aperçu du jour touché : date, kcal sur l'objectif, repas notés
    private var preview: some View {
        
        VStack(alignment: .leading, spacing: Styles.innerSpacing) {
            
            Text(viewModel.previewTitle)
                .zakfitFont(Styles.labelFont)
                .foregroundStyle(Styles.tertiaryColor)
                .accessibilityAddTraits(.isHeader)
            
            if let error = viewModel.previewError {
                
                Text(error)
                    .zakfitFont(Styles.messageFont)
                    .foregroundStyle(Styles.secondaryColor)
                
                InlineButton(title: "Réessayer", icon: .wifiOff) { Task { await viewModel.select(viewModel.selectedDay) } }
                
            } else {
                
                MacroBar(title: "Calories", progress: viewModel.previewProgress, value: viewModel.previewKcalText, layout: .normal)
                
                if viewModel.previewMeals.isEmpty {
                    
                    Text(viewModel.isLoadingPreview ? " " : "Aucun repas ce jour-là.")
                        .zakfitFont(Styles.messageFont)
                        .foregroundStyle(Styles.secondaryColor)
                    
                } else {
                    
                    HStack(spacing: Styles.badgeSpacing) {
                        
                        ForEach(viewModel.previewMeals) { meal in
                            
                            Badge(title: meal.title, icon: nil)
                            
                        }
                        
                    }
                    
                }
                
            }
            
        }
        .redacted(reason: viewModel.isLoadingPreview ? .placeholder : [])
        
    }
    
    //Afficher le jour dans l'écran Repas et fermer
    private func choose(_ day: Date) {
        
        onSelect(day)
        dismiss()
        
    }
    
}

fileprivate struct Styles {
    
    static let sectionSpacing = AppToken.Spacing.xl5
    static let innerSpacing = AppToken.Spacing.s
    static let badgeSpacing = AppToken.Spacing.xs
    static let padding = AppToken.Spacing.xl3
    static let buttonPadding = AppToken.Spacing.l
    static let background = AppColor.Background.surface
    static let titleFont = AppFont.Title.title1
    static let labelFont = AppFont.Number.label
    static let messageFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let tertiaryColor = AppColor.Text.tertiary
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    Color.clear.sheet(isPresented: .constant(true)) {
        
        DayPickerScreen(day: Date(), mealService: PreviewMealService()) { _ in }
        
    }
    
}
