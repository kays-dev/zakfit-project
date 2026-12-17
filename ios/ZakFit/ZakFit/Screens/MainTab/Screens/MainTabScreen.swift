// Barre d'onglets native (verre) : Résumé, Repas, Activités, Historique, et le rond « + » qui ouvre le menu au-dessus de la barre.

import SwiftUI

struct MainTabScreen: View {
    
    @State private var viewModel = MainTabViewModel()
    @Environment(ProfileStore.self) private var profileStore
    
    let profileService: any ProfileServicing
    let goalService: any GoalServicing
    let foodService: any FoodServicing
    let activityService: any ActivityServicing
    let mealService: any MealServicing
    
    var body: some View {
        
        // « + » est un onglet : iOS le sélectionne avant que l'app ne revienne à l'onglet courant ; ce retour se fait sans animation (pas d'effet de resélection)
        TabView(selection: Binding(get: { viewModel.selectedTab }, set: { tab in
            
            guard tab == .add else { return viewModel.select(tab) }
            
            var transaction = Transaction()
            transaction.disablesAnimations = true
            
            withTransaction(transaction) { viewModel.returnToContentTab() }
            withAnimation(.easeOut(duration: Styles.animationDuration)) { viewModel.toggleAddMenu() }
            
        })) {
            
            Tab("Résumé", image: AppImage.Icon.layoutGrid.rawValue, value: MainTab.summary) {
                
                NavigationStack {
                    
                    SummaryScreen(profileStore: profileStore, profileService: profileService, goalService: goalService, mealService: mealService, foodService: foodService, activityService: activityService, dataVersion: viewModel.dataVersion, onDataChange: { viewModel.didChangeData() })
                    
                }
                
            }
            
            Tab("Repas", image: AppImage.Icon.utensils.rawValue, value: MainTab.meals) {
                
                NavigationStack {
                    
                    MealsScreen(mealService: mealService, foodService: foodService, dataVersion: viewModel.dataVersion, onDataChange: { viewModel.didChangeData() }) { mealType in
                        
                        viewModel.addFood(to: mealType)
                        
                    }
                    
                }
                
            }
            
            Tab("Activités", image: AppImage.Icon.activity.rawValue, value: MainTab.activities) {
                
                NavigationStack {
                    
                    ActivitiesScreen(activityService: activityService, mealService: mealService, dataVersion: viewModel.dataVersion) {
                        
                        viewModel.open(.addActivity)
                        
                    }
                    
                }
                
            }
            
            Tab("Historique", image: AppImage.Icon.chartColumn.rawValue, value: MainTab.history) {
                
                NavigationStack { HistoryScreen(profileService: profileService, activityService: activityService, mealService: mealService, dataVersion: viewModel.dataVersion) }
                
            }
            
            // Rond séparé, à droite de la capsule (rôle choisi selon la version d'iOS, voir addTabRole)
            Tab(value: MainTab.add, role: addTabRole) {
                
                Color.clear
                
            } label: {
                
                Label(viewModel.addButtonLabel, image: viewModel.addButtonIcon.rawValue)
                
            }
            
        }
        .tint(AppColor.Accent.graphic)
        .overlay(alignment: .bottom) {
            
            if viewModel.isAddMenuOpen {
                
                ZStack(alignment: .bottom) {
                    
                    // Sans voile (comme Bevel, F35) : la page et la barre d'onglets restent visibles ; toucher en dehors referme le menu
                    Styles.menuBackdrop
                        .contentShape(Rectangle())
                        .ignoresSafeArea()
                        .onTapGesture { viewModel.closeAddMenu() }
                        .accessibilityLabel("Fermer le menu")
                        .accessibilityAddTraits(.isButton)
                        
                    AddMenuScreen { action in
                        
                        viewModel.open(action)
                        
                    }
                    .padding(.horizontal, Styles.menuHorizontalPadding)
                    .padding(.bottom, Styles.addMenuBottomPadding)
                    // VoiceOver : le menu se lit seul, et le geste « Z » le referme
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape) { viewModel.closeAddMenu() }
                    
                }
                // Apparaît en fondu, à peine agrandi depuis la barre (comme Bevel), sans glisser du bas
                .transition(.opacity.combined(with: .scale(scale: Styles.menuAppearScale, anchor: .bottom)))
                
            }
            
        }
        .animation(.easeOut(duration: Styles.animationDuration), value: viewModel.isAddMenuOpen)
        .sheet(item: $viewModel.presentedAction) { action in
            
            Group {
                
                switch action {
                    
                case .searchFood, .createFood :
                    // « Créer un aliment » ouvre Ajouter un aliment avec la création par-dessus : la fiche et le cadre suivent
                    AddFoodScreen(foodService: foodService, mealService: mealService, goalService: goalService, mealType: viewModel.addMealType ?? .suggested(), startsWithCreate: action == .createFood) { added in
                        
                        viewModel.didAdd(added > 1 ? "\(added) aliments ajoutés" : "1 aliment ajouté")
                        
                    }
                case .addActivity :
                    AddActivityScreen(activityService: activityService) { activity in
                        
                        viewModel.didAdd("Séance ajoutée · \(activity.activityType.title), \(activity.durationMin) min")
                        
                    }
                    
                default :
                    ComingSoonScreen(action: action)
                    
                }
                
            }
            .presentationDragIndicator(.visible)
            
        }
        // Confirmation d'un ajout, juste au-dessus de la barre d'onglets
        .overlay(alignment: .bottom) {
            
            if let message = viewModel.toastMessage {
                
                Toast(message: message)
                    .padding(.bottom, Styles.menuBottomPadding)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    
            }
            
        }
        .animation(.easeOut(duration: Styles.animationDuration), value: viewModel.toastMessage)
        .onChange(of: viewModel.toastMessage) { _, message in
            
            // VoiceOver annonce la confirmation
            if let message { AccessibilityNotification.Announcement(message).post() }
            
        }
        
    }
    
}

extension MainTabScreen {
    
    // « + » séparé : iOS 26 sépare l'onglet « recherche » ; iOS 27 le remet dans la barre et sépare à la place l'onglet « prominent »
    private var addTabRole: TabRole {
        
        if #available(iOS 27, *) {
            
            return .prominent
            
        }
        
        return .search
        
    }
    
}

fileprivate struct Styles {
    
    // Fond du menu « + » : transparent, il ne sert qu'à capter le toucher en dehors
    static let menuBackdrop = Color.clear
    
    static let menuHorizontalPadding = AppToken.Spacing.l
    // Hauteur de la barre d'onglets + écart, au-dessus de la zone sûre : le menu flotte juste au-dessus de la barre
    static let menuBottomPadding = AppToken.Size.tabBar + AppToken.Spacing.xl2
    // Menu « + » plus près de la barre (comme Bevel) ; échelle de départ de son apparition (réglage d'animation, pas du design)
    static let addMenuBottomPadding = AppToken.Size.tabBar + AppToken.Spacing.s
    static let menuAppearScale = 0.96
    static let animationDuration = AppToken.Animation.base
    
}

#Preview {
    
    MainTabScreen(profileService: PreviewProfileService(), goalService: PreviewGoalService(), foodService: PreviewFoodService(), activityService: PreviewActivityService(), mealService: PreviewMealService())
        .environment(SessionStore(keychain: KeychainService(service: "Preview"), service: PreviewAuthService()))
        .environment(ProfileStore(service: PreviewProfileService()))
        
}
