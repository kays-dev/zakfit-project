// Tests de la story ios-app-shell (F03) : premier écran selon la session, menu « + » de la barre d'onglets.

import Testing
@testable import ZakFit

@MainActor
@Suite("F03 · ios-app-shell : l'app s'ouvre sur le bon écran")
struct IosAppShellTests {
    
    @Test("Une session enregistrée ouvre la barre d'onglets")
    func testSavedSessionOpensTabBar() async {
        
        // Arrange : préparer
        // Un token déjà enregistré
        let store = SessionStore(keychain: InMemoryTokenStore(token: "jeton-valide"), service: StubAuthService())
        
        // Act : agir
        // Restaurer la session au lancement
        await store.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
        
        // Assert : vérifier
        // Connecté, et le lancement est terminé
        #expect(store.isLoggedIn)
        #expect(!store.isRestoring)
        
    }
    
    @Test("Sans session enregistrée, l'app s'ouvre sur la connexion")
    func testNoSessionOpensLogIn() async {
        
        // Arrange : préparer
        // Aucun token
        let store = SessionStore(keychain: InMemoryTokenStore(), service: StubAuthService())
        
        // Act : agir
        await store.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
        
        // Assert : vérifier
        // Pas connecté, sans message d'erreur
        #expect(!store.isLoggedIn)
        #expect(store.errorMessage == nil)
        
    }
    
    @Test("Un onglet s'affiche quand on le touche ; le « + » ouvre le menu sans le quitter, et devient « × »")
    func testAddButtonOpensMenuAndKeepsTab() {
        
        // Arrange : préparer
        // L'utilisateur touche l'onglet Repas
        let viewModel = MainTabViewModel()
        viewModel.select(.meals)
        #expect(viewModel.selectedTab == .meals)
        
        // Act : agir
        // Toucher le « + »
        viewModel.select(.add)
        
        // Assert : vérifier
        // Menu ouvert, onglet Repas toujours affiché, « + » devenu « × »
        #expect(viewModel.isAddMenuOpen)
        #expect(viewModel.selectedTab == .meals)
        #expect(viewModel.addButtonIcon == .close)
        
        // Act : agir
        // Choisir « Créer un aliment »
        viewModel.open(.createFood)
        
        // Assert : vérifier
        // Le menu se ferme et la modale s'ouvre
        #expect(!viewModel.isAddMenuOpen)
        #expect(viewModel.presentedAction == .createFood)
        
    }
    
}
