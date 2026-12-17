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
    // Repas choisi depuis une carte de l'écran Repas (sinon celui de l'heure)
    private(set) var addMealType: MealType?
    // Change à chaque ajout : l'écran Repas se recharge sans relancer l'app
    private(set) var dataVersion = 0
    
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
        
        returnToContentTab()
        toggleAddMenu()
        
    }
    
    //« + » touché : l'onglet courant reste choisi (« + » n'est pas une page)
    func returnToContentTab() {
        
        selectedTab = lastContentTab
        
    }
    
    //Ouvrir ou fermer le menu « + »
    func toggleAddMenu() {
        
        isAddMenuOpen.toggle()
        
    }
    
    //Afficher une confirmation qui se ferme seule après 4 s
    func showToast(_ message: String) {
        
        toastMessage = message
        
        Task { [weak self] in
            
            try? await Task.sleep(for: .seconds(4))
            if self?.toastMessage == message { self?.toastMessage = nil }
            
        }
        
    }
    
    //Ouvrir la modale d'une action du menu, et refermer le menu
    func open(_ action: AddMenuAction) {
        
        isAddMenuOpen = false
        addMealType = nil
        presentedAction = action
        
    }
    
    //« + Ajouter un aliment » d'une carte de repas : Ajouter un aliment s'ouvre sur ce repas
    func addFood(to mealType: MealType) {
        
        isAddMenuOpen = false
        addMealType = mealType
        presentedAction = .searchFood
        
    }
    
    //Un repas ou une activité vient d'être ajouté : confirmation et données à recharger
    func didAdd(_ message: String) {
        
        dataVersion += 1
        showToast(message)
        
    }
    
    //Une ligne de repas modifiée, déplacée ou retirée, un repas supprimé (Repas, Résumé) : tous les onglets se rechargent
    func didChangeData() {
        
        dataVersion += 1
        
    }
    
    //Fermer le menu (toucher en dehors)
    func closeAddMenu() {
        
        isAddMenuOpen = false
        
    }
    
}
