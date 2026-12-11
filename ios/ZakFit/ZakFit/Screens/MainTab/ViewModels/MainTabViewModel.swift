// État de la barre d'onglets : onglet affiché, menu « + » ouvert ou fermé, modale ouverte depuis le menu.

import Foundation
import Observation

@MainActor
@Observable
final class MainTabViewModel {
    
    // MARK: - État
    var selectedTab: MainTab = .summary
    private(set) var isAddMenuOpen = false
    var presentedAction: AddMenuAction?
    // Confirmation affichée après un ajout (toast)
    private(set) var toastMessage: String?
    
    // MARK: - Données
    private var lastContentTab: MainTab = .summary
    
    // MARK: - Sortie pour affichage
    var addButtonIcon: AppImage.Icon {
        
        isAddMenuOpen ? .close : .plus
        
    }
    
    var addButtonLabel: String {
        
        isAddMenuOpen ? "Fermer le menu" : "Ajouter"
        
    }
    
    // MARK: - Intentions
    
    //Changer d'onglet : le « + » ouvre ou ferme le menu et l'onglet courant reste affiché
    func select(_ tab: MainTab) {
        
        guard tab == .add else {
            
            selectedTab = tab
            lastContentTab = tab
            isAddMenuOpen = false
            
            return
            
        }
        
        selectedTab = lastContentTab
        isAddMenuOpen.toggle()
        
    }
    
    //Ouvrir la modale d'une action du menu, et refermer le menu
    //Afficher une confirmation qui se ferme seule après 4 s
    func showToast(_ message: String) {
        
        toastMessage = message
        
        Task { [weak self] in
            
            try? await Task.sleep(for: .seconds(4))
            if self?.toastMessage == message { self?.toastMessage = nil }
            
        }
        
    }
    
    func open(_ action: AddMenuAction) {
        
        isAddMenuOpen = false
        presentedAction = action
        
    }
    
    //Fermer le menu (toucher en dehors)
    func closeAddMenu() {
        
        isAddMenuOpen = false
        
    }
    
}
