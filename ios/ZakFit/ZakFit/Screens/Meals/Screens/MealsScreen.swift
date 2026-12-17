// Repas (onglet 2) : journal du jour choisi, résumé (consommé, restant, brûlé, macros), filtres, une carte par repas (List, pour glisser une ligne).
// Le bouton calendrier ouvre la modale « Choisir un jour » ; un autre jour qu'aujourd'hui s'affiche sous le titre.
// Toucher une ligne ouvre la fiche de l'aliment (modifier, retirer) ; la poubelle d'une carte supprime le repas après une alerte.

import SwiftUI

struct MealsScreen: View {
    
    @State private var viewModel: MealsViewModel
    @State private var isCalendarPresented = false
    
    let mealService: any MealServicing
    // Change après chaque ajout (menu « + » ou carte) : la journée se recharge
    let dataVersion: Int
    // « + Ajouter un aliment » : Ajouter un aliment s'ouvre sur ce repas
    let onAddFood: (MealType) -> Void
    
    init(mealService: any MealServicing, foodService: any FoodServicing, dataVersion: Int = 0, onDataChange: @escaping () -> Void = { }, onAddFood: @escaping (MealType) -> Void = { _ in }) {
        
        let viewModel = MealsViewModel(service: mealService, foodService: foodService)
        // Une modification recharge aussi les autres onglets (Résumé, Historique)
        viewModel.editor.onChange = onDataChange
        _viewModel = State(initialValue: viewModel)
        self.mealService = mealService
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
            
            // Bouton natif de la barre du haut (verre d'iOS 26) : modale « Choisir un jour » ; orange (verre teinté) quand un autre jour est choisi
            ToolbarItem(placement: .topBarTrailing) {
                
                if viewModel.isCalendarActive {
                    
                    calendarButton
                        .buttonStyle(.glassProminent)
                        .tint(Styles.calendarActiveColor)
                        .accessibilityAddTraits(.isSelected)
                        
                } else {
                    
                    calendarButton
                        .tint(Styles.toolbarButtonColor)
                        
                }
                
            }
            
        }
        .sheet(isPresented: $isCalendarPresented) {
            
            DayPickerScreen(day: viewModel.day, mealService: mealService) { day in
                
                Task { await viewModel.select(day: day) }
                
            }
            .presentationDragIndicator(.visible)
            
        }
        .sheet(item: Binding(get: { viewModel.editor.editing }, set: { viewModel.editor.editing = $0 })) { line in
            
            FoodDetailScreen(food: line.food, item: line.item, mealType: line.meal.mealType, dailyCalories: viewModel.dailyCalories) {
                
                Task { await viewModel.editor.removeEditing() }
                
            } onSave: { selection in
                
                Task { await viewModel.editor.save(selection) }
                
            }
            .presentationDragIndicator(.visible)
            
        }
        // Alerte native de suppression d'un repas
        .alert("Supprimer ce repas ?", isPresented: Binding(get: { viewModel.mealToDelete != nil }, set: { if !$0 { viewModel.mealToDelete = nil } }), presenting: viewModel.mealToDelete) { meal in
            
            Button("Supprimer", role: .destructive) { Task { await viewModel.confirmDelete(meal) } }
            Button("Annuler", role: .cancel) { }
            
        } message: { meal in
            
            Text(viewModel.deleteMessage(for: meal))
            
        }
        .alert("Action impossible", isPresented: Binding(get: { viewModel.editor.actionError != nil }, set: { if !$0 { viewModel.editor.actionError = nil } })) {
            
            Button("OK", role: .cancel) { }
            
        } message: {
            
            Text(viewModel.editor.actionError ?? "")
            
        }
        // À l'ouverture de l'onglet, puis après chaque ajout
        .task(id: dataVersion) { await viewModel.load() }
        // Couleur de base pour tout l'écran (alertes : « Annuler » en blanc, pas l'orange de l'app)
        .tint(Styles.baseTint)
        
    }
    
    // Bouton calendrier : modale « Choisir un jour »
    private var calendarButton: some View {
        
        Button { isCalendarPresented = true } label: {
            
            AppImage.Icon.calendar.image
            
        }
        .accessibilityLabel("Choisir un jour")
        
    }
    
    // List (et non ScrollView) : le glissement natif d'une ligne ; les blocs hors cartes sont dans l'en-tête de la première section
    // (une ligne de section est découpée par l'arrondi d'iOS, qui coupait les puces aux bords)
    private var content: some View {
        
        List {
            
            Section {
                
            } header: {
                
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
                                .buttonStyle(.borderless)
                                
                        }
                        
                    }
                    
                    DaySummaryCard(consumed: viewModel.consumedText, burned: viewModel.burnedText, remaining: viewModel.remainingText, ringCaption: viewModel.ringCaption, ringProgress: viewModel.ringProgress, macros: viewModel.macros)
                    
                    filters
                    
                    if viewModel.meals.isEmpty { emptyCard }
                    
                }
                .textCase(nil)
                .listRowInsets(Styles.plainInsets)
                
            }
            
            ForEach(viewModel.meals) { meal in
                
                MealCard(meal: meal, onAdd: viewModel.canAdd ? { onAddFood(meal.mealType) } : nil) { item in
                    
                    Task { await viewModel.editor.open(item, in: meal) }
                    
                } onRemove: { item in
                    
                    Task { await viewModel.editor.remove(item, from: meal) }
                    
                } onDelete: {
                    
                    viewModel.askDelete(meal)
                    
                }
                
            }
            
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(Styles.listSpacing)
        .listSectionMargins(.horizontal, Styles.padding)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .contentMargins(.top, Styles.topPadding, for: .scrollContent)
        .contentMargins(.bottom, Styles.bottomPadding, for: .scrollContent)
        .refreshable { await viewModel.load() }
        
    }
    
    // Puces de filtre, défilement horizontal (maquettes)
    private var filters: some View {
        
        ScrollView(.horizontal, showsIndicators: false) {
            
            HStack(spacing: Styles.chipSpacing) {
                
                ForEach(MealsViewModel.Filter.allCases) { filter in
                    
                    Chip(title: filter.title, icon: filter.icon, isSelected: viewModel.filter == filter) {
                        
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
    
}

fileprivate struct Styles {
    
    static let sectionSpacing = AppToken.Spacing.xl4
    static let listSpacing = AppToken.Spacing.l
    static let chipSpacing = AppToken.Spacing.xs
    static let emptySpacing = AppToken.Spacing.s
    static let padding = AppToken.Spacing.xl3
    static let plainInsets = EdgeInsets()
    // Même écart sous le titre que les autres onglets
    static let topPadding = AppToken.Spacing.xl4
    // Place pour la barre d'onglets
    static let bottomPadding = AppToken.Size.tabBar + AppToken.Spacing.xl5
    static let cardHorizontalPadding = AppToken.Spacing.xl3
    static let emptyVerticalPadding = AppToken.Scale.primitive28
    static let radius = AppToken.Radius.card
    static let background = AppColor.Background.base
    static let cardBackground = AppColor.Background.surface
    static let dayFont = AppFont.Text.footnote
    static let dayButtonFont = AppFont.Text.subhead
    static let emptyTitleFont = AppFont.Title.title2
    static let emptyMessageFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let accentColor = AppColor.Accent.text
    static let baseTint = AppColor.Text.primary
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    // Calendrier quand un autre jour est choisi (comme l'Historique)
    static let calendarActiveColor = AppColor.Accent.graphic
    
}

#Preview {
    
    NavigationStack { MealsScreen(mealService: PreviewMealService(), foodService: PreviewFoodService()) }
    
}
