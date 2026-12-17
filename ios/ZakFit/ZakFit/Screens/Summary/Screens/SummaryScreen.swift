// Résumé (onglet 1) : « Bonjour Kayla » et l'avatar (Profil), encadrés du genre et de l'objectif calorique, bande des jours, cartes Aujourd'hui, Nutrition et Activité, les 4 repas et leurs aliments (toucher : fiche « Modifier », F35), les séances du jour (« Rien de noté pour ce jour » sans séance).

import SwiftUI

struct SummaryScreen: View {
    
    @State private var viewModel: SummaryViewModel
    @State private var isProfilePresented = false
    @State private var isGoalsPresented = false
    
    // Profil partagé par l'app (prénom, genre) ; le Profil s'ouvre dessus
    let profileStore: ProfileStore
    let profileService: any ProfileServicing
    let goalService: any GoalServicing
    // Change après chaque ajout (menu « + ») ou modification d'une ligne : le jour se recharge
    let dataVersion: Int
    
    init(profileStore: ProfileStore, profileService: any ProfileServicing, goalService: any GoalServicing, mealService: any MealServicing, foodService: any FoodServicing, activityService: any ActivityServicing, dataVersion: Int = 0, onDataChange: @escaping () -> Void = { }) {
        
        let viewModel = SummaryViewModel(profileStore: profileStore, profileService: profileService, mealService: mealService, foodService: foodService, activityService: activityService)
        // Une modification recharge aussi les autres onglets (Repas, Historique)
        viewModel.editor.onChange = onDataChange
        _viewModel = State(initialValue: viewModel)
        self.profileStore = profileStore
        self.profileService = profileService
        self.goalService = goalService
        self.dataVersion = dataVersion
        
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
        .screenTitle(viewModel.greeting)
        .toolbar {
            
            // Bouton natif de la barre du haut (verre d'iOS 26)
            ToolbarItem(placement: .topBarTrailing) {
                
                Button {
                    
                    isProfilePresented = true
                    
                } label: {
                    
                    AppImage.Icon.user.image
                    
                }
                .accessibilityLabel("Ouvrir le profil")
                .tint(Styles.toolbarButtonColor)
                
            }
            
        }
        .fullScreenCover(isPresented: $isProfilePresented, onDismiss: { Task { await viewModel.load() } }) {
            
            ProfileScreen(profileStore: profileStore, profileService: profileService, goalService: goalService)
            
        }
        .fullScreenCover(isPresented: $isGoalsPresented, onDismiss: { Task { await viewModel.load() } }) {
            
            GoalsScreen(goalService: goalService)
            
        }
        .sheet(item: Binding(get: { viewModel.editor.editing }, set: { viewModel.editor.editing = $0 })) { line in
            
            FoodDetailScreen(food: line.food, item: line.item, mealType: line.meal.mealType, dailyCalories: viewModel.dailyCalories) {
                
                Task { await viewModel.editor.removeEditing() }
                
            } onSave: { selection in
                
                Task { await viewModel.editor.save(selection) }
                
            }
            .presentationDragIndicator(.visible)
            
        }
        .alert("Action impossible", isPresented: Binding(get: { viewModel.editor.actionError != nil }, set: { if !$0 { viewModel.editor.actionError = nil } })) {
            
            Button("OK", role: .cancel) { }
            
        } message: {
            
            Text(viewModel.editor.actionError ?? "")
            
        }
        // À l'ouverture de l'onglet, puis après chaque ajout ou modification
        .task(id: dataVersion) { await viewModel.load() }
        
    }
    
    private var content: some View {
        
        ScrollView(.vertical, showsIndicators: false) {
            
            VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                
                VStack(alignment: .leading, spacing: Styles.headerSpacing) {
                    
                    if viewModel.showsGenderBanner {
                        
                        InfoCard(title: "Affine ton objectif", message: "Indique ton genre pour un calcul de tes calories plus précis.", actionTitle: "Compléter mon profil", onAction: { isProfilePresented = true }, onClose: { viewModel.dismissGenderBanner() })
                        
                    }
                    
                    if viewModel.showsGoalBanner {
                        
                        InfoCard(title: "Aucun objectif calorique", message: "Pas d'objectif calorique défini à ce jour. Définis-le pour suivre tes calories restantes.", actionTitle: "Définir mon objectif", onAction: { isGoalsPresented = true })
                        
                    }
                    
                    dayStrip
                    
                }
                
                section("Résumé") {
                    
                    CaloriesCard(remaining: viewModel.remainingText, caption: viewModel.remainingCaption, burned: viewModel.burnedText, ringProgress: viewModel.ringProgress, ringValue: viewModel.ringText)
                    
                    NutritionCard(macros: viewModel.macros)
                    
                    ActivitySummaryCard(minutes: viewModel.minutesText, weekMinutes: viewModel.weekMinutesText, weekProgress: viewModel.weekProgress, sessions: viewModel.sessionsText, lastActivity: viewModel.lastActivityText)
                    
                }
                
                // Les 4 repas, toujours affichés, même un jour vide ; leurs aliments en lignes
                section("Repas") {
                    
                    ForEach(viewModel.mealCards) { card in
                        
                        MealCardCompact(mealType: card.mealType, kcal: card.kcalText, items: card.items) { item in
                            
                            guard let meal = card.meal else { return }
                            
                            Task { await viewModel.editor.open(item, in: meal) }
                            
                        }
                        
                    }
                    
                }
                
                // Séances du jour ; sans séance, une phrase
                section("Activités") {
                    
                    if viewModel.activities.isEmpty {
                        
                        Text("Rien de noté pour ce jour")
                            .zakfitFont(Styles.emptyFont)
                            .foregroundStyle(Styles.emptyColor)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            
                    } else {
                        
                        ForEach(viewModel.activities, id: \.id) { activity in
                            
                            ActivityCardCompact(activity: activity)
                            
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
    
    // Bande des jours : la semaine du jour choisi, du lundi au dimanche
    private var dayStrip: some View {
        
        HStack {
            
            ForEach(viewModel.weekDays) { day in
                
                DayItem(day: day) { Task { await viewModel.select(day: day.date) } }
                
                if day.id != viewModel.weekDays.last?.id { Spacer(minLength: Styles.dayMinSpacing) }
                
            }
            
        }
        
    }
    
    // Section titrée (« RÉSUMÉ », « REPAS », « ACTIVITÉS ») et ses cartes
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        
        VStack(alignment: .leading, spacing: Styles.sectionTitleSpacing) {
            
            SectionTitle(title: title)
            
            VStack(spacing: Styles.cardSpacing) {
                
                content()
                
            }
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let sectionSpacing = AppToken.Spacing.xl5
    static let headerSpacing = AppToken.Spacing.xl4
    static let sectionTitleSpacing = AppToken.Spacing.s
    static let cardSpacing = AppToken.Spacing.l
    static let dayMinSpacing = AppToken.Spacing.xs3
    static let padding = AppToken.Spacing.xl3
    // Même écart sous le titre que les autres onglets
    static let topPadding = AppToken.Spacing.xl4
    // Place pour la barre d'onglets
    static let bottomPadding = AppToken.Size.tabBar + AppToken.Spacing.xl5
    static let background = AppColor.Background.base
    static let emptyFont = AppFont.Text.body
    static let emptyColor = AppColor.Text.secondary
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    let profileStore = ProfileStore(service: PreviewProfileService())
    
    NavigationStack { SummaryScreen(profileStore: profileStore, profileService: PreviewProfileService(), goalService: PreviewGoalService(), mealService: PreviewMealService(), foodService: PreviewFoodService(), activityService: PreviewActivityService()) }
        .environment(SessionStore(keychain: KeychainService(service: "Preview"), service: PreviewAuthService()))
        .task { _ = try? await profileStore.load() }
        
}
