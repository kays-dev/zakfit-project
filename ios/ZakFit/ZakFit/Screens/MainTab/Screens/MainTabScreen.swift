// Barre d'onglets native (verre) : Résumé, Repas, Activités, Historique, et le rond « + » qui ouvre le menu au-dessus de la barre.

import SwiftUI

struct MainTabScreen: View {
    
    @State private var viewModel = MainTabViewModel()
    
    let profileService: any ProfileServicing
    
    var body: some View {
        
        TabView(selection: Binding(get: { viewModel.selectedTab }, set: { viewModel.select($0) })) {
            
            Tab("Résumé", image: AppImage.Icon.layoutGrid.rawValue, value: MainTab.summary) {
                
                NavigationStack { SummaryScreen(profileService: profileService) }
                
            }
            
            Tab("Repas", image: AppImage.Icon.utensils.rawValue, value: MainTab.meals) {
                
                NavigationStack { MealsScreen() }
                
            }
            
            Tab("Activités", image: AppImage.Icon.activity.rawValue, value: MainTab.activities) {
                
                NavigationStack { ActivitiesScreen() }
                
            }
            
            Tab("Historique", image: AppImage.Icon.chartColumn.rawValue, value: MainTab.history) {
                
                NavigationStack { HistoryScreen() }
                
            }
            
            // Rôle « recherche » : iOS l'affiche en rond séparé, à droite de la capsule
            Tab(value: MainTab.add, role: .search) {
                
                Color.clear
                
            } label: {
                
                Label(viewModel.addButtonLabel, image: viewModel.addButtonIcon.rawValue)
                
            }
            
        }
        .tint(AppColor.Accent.graphic)
        .overlay(alignment: .bottom) {
            
            if viewModel.isAddMenuOpen {
                
                ZStack(alignment: .bottom) {
                    
                    // Voile : toucher en dehors referme le menu
                    AppColor.Background.scrim
                        .ignoresSafeArea()
                        .onTapGesture { viewModel.closeAddMenu() }
                        .accessibilityLabel("Fermer le menu")
                        .accessibilityAddTraits(.isButton)
                    
                    AddMenuScreen { action in
                        
                        viewModel.open(action)
                        
                    }
                    .padding(.horizontal, Styles.menuHorizontalPadding)
                    .padding(.bottom, Styles.menuBottomPadding)
                    // VoiceOver : le menu se lit seul, et le geste « Z » le referme
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape) { viewModel.closeAddMenu() }
                    
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
                
            }
            
        }
        .animation(.easeOut(duration: Styles.animationDuration), value: viewModel.isAddMenuOpen)
        .sheet(item: $viewModel.presentedAction) { action in
            
            ComingSoonScreen(action: action)
                .presentationDragIndicator(.visible)
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let menuHorizontalPadding = AppToken.Spacing.l
    // Hauteur de la barre d'onglets + écart, au-dessus de la zone sûre : le menu flotte juste au-dessus de la barre
    static let menuBottomPadding = AppToken.Size.tabBar + AppToken.Spacing.xl2
    static let animationDuration = AppToken.Animation.base
    
}

#Preview {
    
    MainTabScreen(profileService: PreviewProfileService())
        .environment(SessionStore(keychain: KeychainService(service: "Preview"), service: PreviewAuthService()))
    
}
