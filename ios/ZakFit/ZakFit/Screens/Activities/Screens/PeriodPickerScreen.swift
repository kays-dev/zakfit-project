// Choisir une période (modale .sheet depuis le bouton calendrier des écrans Activités et Historique) : calendrier du mois, Jour / Semaine / Mois, aperçu, « Aujourd'hui » et « Voir cette période ».

import SwiftUI

struct PeriodPickerScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: PeriodPickerViewModel
    
    // Jour de référence et période choisis : l'écran Activités les affiche
    let onSelect: (Date, ActivityPeriod) -> Void
    // « Aujourd'hui » : retour à la semaine en cours
    let onToday: () -> Void
    
    init(day: Date, period: ActivityPeriod, activityService: any ActivityServicing, mealService: any MealServicing, onSelect: @escaping (Date, ActivityPeriod) -> Void, onToday: @escaping () -> Void) {
        
        _viewModel = State(initialValue: PeriodPickerViewModel(activityService: activityService, mealService: mealService, day: day, period: period))
        self.onSelect = onSelect
        self.onToday = onToday
        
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
                    
                    SegmentedControl(options: ActivityPeriod.allCases, selection: viewModel.period, title: \.title) { period in
                        
                        Task { await viewModel.select(period: period) }
                        
                    }
                    
                    preview
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.bottom, Styles.padding)
                
            }
            .background { Styles.background.ignoresSafeArea() }
            .safeAreaInset(edge: .bottom) {
                
                // « Aujourd'hui » à gauche, « Voir cette période » à droite (maquette)
                HStack(spacing: Styles.innerSpacing) {
                    
                    AppButton(title: "Aujourd'hui", style: .secondary) {
                        
                        onToday()
                        dismiss()
                        
                    }
                    
                    AppButton(title: "Voir cette période") {
                        
                        onSelect(viewModel.selectedDay, viewModel.period)
                        dismiss()
                        
                    }
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.bottom, Styles.buttonPadding)
                
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                
                ToolbarItem(placement: .topBarLeading) {
                    
                    Text("Choisir une période")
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
    
    // Aperçu de la période : libellé, séances et minutes, types pratiqués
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
                
                Text(viewModel.isLoadingPreview ? " " : viewModel.previewText)
                    .zakfitFont(Styles.summaryFont)
                    .foregroundStyle(Styles.primaryColor)
                
                if !viewModel.previewTypes.isEmpty {
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        
                        HStack(spacing: Styles.badgeSpacing) {
                            
                            ForEach(viewModel.previewTypes) { type in
                                
                                Badge(title: type.title, icon: nil, tone: .activity)
                                
                            }
                            
                        }
                        
                    }
                    .scrollClipDisabled()
                    
                }
                
            }
            
        }
        .redacted(reason: viewModel.isLoadingPreview ? .placeholder : [])
        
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
    static let summaryFont = AppFont.Text.footnote
    static let messageFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let tertiaryColor = AppColor.Text.tertiary
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    Color.clear.sheet(isPresented: .constant(true)) {
        
        PeriodPickerScreen(day: Date(), period: .week, activityService: PreviewActivityService(), mealService: PreviewMealService(), onSelect: { _, _ in }, onToday: { })
        
    }
    
}
