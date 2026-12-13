// Repas (onglet 2) : journal du jour choisi, résumé (consommé, restant, brûlé, macros), filtres, une carte par repas.
// Le bouton calendrier ouvre un petit calendrier en bulle ; un autre jour qu'aujourd'hui s'affiche sous le titre.

import SwiftUI

struct MealsScreen: View {
    
    @State private var viewModel: MealsViewModel
    @State private var isCalendarPresented = false
    
    // Change après chaque ajout (menu « + » ou carte) : la journée se recharge
    let dataVersion: Int
    // « + Ajouter un aliment » : Ajouter un aliment s'ouvre sur ce repas
    let onAddFood: (MealType) -> Void
    
    init(mealService: any MealServicing, dataVersion: Int = 0, onAddFood: @escaping (MealType) -> Void = { _ in }) {
        
        _viewModel = State(initialValue: MealsViewModel(service: mealService))
        self.dataVersion = dataVersion
        self.onAddFood = onAddFood
        
    }
    
    var body: some View {
        
        Group {
            
            switch viewModel.loadState {
            
            case .loading :
                LoadingView()
            
            case .failed(let message) :
                ErrorStateView(message: message) { Task { await viewModel.load() } }
            
            case .loaded :
                content
                
            }
            
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Styles.background)
        .screenTitle("Repas")
        .toolbar {
            
            // Bouton natif de la barre du haut (verre d'iOS 26) : petit calendrier en bulle
            ToolbarItem(placement: .topBarTrailing) {
                
                Button {
                    
                    isCalendarPresented = true
                    
                } label: {
                    
                    AppImage.Icon.calendar.image
                    
                }
                .accessibilityLabel("Choisir un jour")
                .tint(Styles.toolbarButtonColor)
                .popover(isPresented: $isCalendarPresented) {
                    
                    calendar
                        .presentationCompactAdaptation(.popover)
                    
                }
                
            }
            
        }
        // À l'ouverture de l'onglet, puis après chaque ajout
        .task(id: dataVersion) { await viewModel.load() }
        
    }
    
    private var content: some View {
        
        ScrollView(.vertical, showsIndicators: false) {
            
            VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                
                if let dayTitle = viewModel.dayTitle {
                    
                    HStack {
                        
                        Text(dayTitle)
                            .zakfitFont(Styles.dayFont)
                            .foregroundStyle(Styles.secondaryColor)
                        
                        Spacer()
                        
                        Button("Aujourd'hui") { Task { await viewModel.goToToday() } }
                            .zakfitFont(Styles.dayButtonFont)
                            .tint(Styles.accentColor)
                        
                    }
                    
                }
                
                DaySummaryCard(consumed: viewModel.consumedText, burned: viewModel.burnedText, remaining: viewModel.remainingText, ringCaption: viewModel.ringCaption, ringProgress: viewModel.ringProgress, macros: viewModel.macros)
                
                VStack(alignment: .leading, spacing: Styles.listSpacing) {
                    
                    filters
                    
                    if viewModel.meals.isEmpty {
                        
                        emptyCard
                        
                    } else {
                        
                        ForEach(viewModel.meals) { meal in
                            
                            MealCard(meal: meal, onAdd: viewModel.canAdd ? { onAddFood(meal.mealType) } : nil)
                            
                        }
                        
                    }
                    
                }
                
            }
            .padding(.horizontal, Styles.padding)
            .padding(.top, Styles.topPadding)
            .padding(.bottom, Styles.bottomPadding)
            
        }
        .refreshable { await viewModel.load() }
        
    }
    
    // Puces de filtre, défilement horizontal (maquettes)
    private var filters: some View {
        
        ScrollView(.horizontal, showsIndicators: false) {
            
            HStack(spacing: Styles.chipSpacing) {
                
                ForEach(MealsViewModel.Filter.allCases) { filter in
                    
                    Chip(title: filter.title, isSelected: viewModel.filter == filter) {
                        
                        Task { await viewModel.select(filter) }
                        
                    }
                    
                }
                
            }
            
        }
        .scrollClipDisabled()
        
    }
    
    // Journée vide (ou filtre sans résultat) : pastille, phrase, « + Ajouter un aliment »
    private var emptyCard: some View {
        
        VStack(spacing: Styles.emptySpacing) {
            
            IconChip(icon: .moonStar, isLarge: true)
            
            Text(viewModel.emptyTitle)
                .zakfitFont(Styles.emptyTitleFont)
                .foregroundStyle(Styles.primaryColor)
                .multilineTextAlignment(.center)
            
            Text(viewModel.emptyMessage)
                .zakfitFont(Styles.emptyMessageFont)
                .foregroundStyle(Styles.secondaryColor)
                .multilineTextAlignment(.center)
            
            if viewModel.canAdd {
                
                InlineButton(title: "Ajouter un aliment", icon: .plus, style: .secondary) {
                    
                    onAddFood(.suggested())
                    
                }
                
            }
            
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Styles.cardHorizontalPadding)
        .padding(.vertical, Styles.emptyVerticalPadding)
        .background(Styles.cardBackground, in: RoundedRectangle(cornerRadius: Styles.radius))
        
    }
    
    // Calendrier natif : jours futurs indisponibles ; un jour choisi ferme la bulle
    private var calendar: some View {
        
        DatePicker("Jour", selection: Binding(get: { viewModel.day }, set: { date in
            
            isCalendarPresented = false
            Task { await viewModel.select(day: date) }
            
        }), in: ...viewModel.lastDay, displayedComponents: .date)
        .datePickerStyle(.graphical)
        .labelsHidden()
        .tint(Styles.accentColor)
        .environment(\.locale, Locale(identifier: "fr_FR"))
        .frame(width: Styles.calendarWidth)
        .padding(Styles.calendarPadding)
        
    }
    
}

fileprivate struct Styles {
    
    static let sectionSpacing = AppToken.Spacing.xl4
    static let listSpacing = AppToken.Spacing.l
    static let chipSpacing = AppToken.Spacing.xs
    static let emptySpacing = AppToken.Spacing.s
    static let padding = AppToken.Spacing.xl3
    // Même écart sous le titre que les autres onglets
    static let topPadding = AppToken.Spacing.xl4
    // Place pour la barre d'onglets
    static let bottomPadding = AppToken.Size.tabBar + AppToken.Spacing.xl5
    static let cardHorizontalPadding = AppToken.Spacing.xl3
    static let emptyVerticalPadding = AppToken.Scale.primitive28
    static let radius = AppToken.Radius.card
    static let calendarWidth = AppToken.Size.calendar
    static let calendarPadding = AppToken.Spacing.s
    static let background = AppColor.Background.base
    static let cardBackground = AppColor.Background.surface
    static let dayFont = AppFont.Text.footnote
    static let dayButtonFont = AppFont.Text.subhead
    static let emptyTitleFont = AppFont.Title.title2
    static let emptyMessageFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let accentColor = AppColor.Accent.text
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    NavigationStack { MealsScreen(mealService: PreviewMealService()) }
    
}
