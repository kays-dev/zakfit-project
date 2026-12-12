// Ajouter un aliment : onglets Rechercher / Mes aliments, recherche en direct (2 lettres au moins) ; le choix de l'aliment (quantité, repas) arrive avec F14.

import Foundation
import Observation

@MainActor
@Observable
final class AddFoodViewModel {
    
    enum Tab: String, CaseIterable, Identifiable {
        
        case search, mine
        
        var id: String { rawValue }
        
        var title: String {
            
            switch self {
                
            case .search : "Rechercher"
            case .mine : "Mes aliments"
                
            }
            
        }
        
        // Icône de la puce (maquettes : loupe, étoile)
        var icon: AppImage.Icon {
            
            switch self {
                
            case .search : .search
            case .mine : .star
                
            }
            
        }
        
    }
    
    // États de la liste : rien à chercher, chargement, erreur, résultats
    enum LoadState: Equatable {
        
        case idle
        case loading
        case failed(String)
        case loaded
        
    }
    
    static let minimumLength = 2
    
    // MARK: - État
    private(set) var loadState: LoadState = .idle
    private var searchTask: Task<Void, Never>?
    
    // MARK: - Données
    var tab: Tab = .search
    var searchText = ""
    private(set) var results: [FoodResponse] = []
    
    private let service: any FoodServicing
    
    init(service: any FoodServicing) {
        
        self.service = service
        
    }
    
    // MARK: - Sortie pour affichage
    
    var trimmedText: String {
        
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        
    }
    
    // Onglet Rechercher sans 2 lettres : on invite à taper
    var needsMoreLetters: Bool {
        
        tab == .search && trimmedText.count < Self.minimumLength
        
    }
    
    // Recherche faite, rien trouvé
    var isEmpty: Bool {
        
        loadState == .loaded && results.isEmpty
        
    }
    
    var emptyMessage: String {
        
        tab == .mine && trimmedText.isEmpty ? "Tu n'as pas encore d'aliment à toi." : "Aucun aliment trouvé."
        
    }
    
    var sectionTitle: String {
        
        tab == .mine ? "Mes aliments" : "Aliments"
        
    }
    
    // MARK: - Intentions
    
    //Texte changé : on cherche après une courte pause (pas un appel par lettre) ; la recherche précédente est annulée
    func scheduleSearch() {
        
        searchTask?.cancel()
        
        searchTask = Task { [weak self] in
            
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            await self?.search()
            
        }
        
    }
    
    //Onglet changé : on cherche tout de suite, en annulant la recherche en cours
    func tabChanged() {
        
        searchTask?.cancel()
        searchTask = Task { [weak self] in await self?.search() }
        
    }
    
    //Chercher maintenant (onglet Rechercher : 2 lettres au moins ; Mes aliments : avec ou sans texte)
    func search() async {
        
        guard !needsMoreLetters else {
            
            results = []
            loadState = .idle
            return
            
        }
        
        loadState = .loading
        
        do {
            
            let found = try await service.search(trimmedText, mine: tab == .mine)
            
            // Une recherche plus récente a pris la main : on n'écrit rien
            guard !Task.isCancelled else { return }
            
            results = found
            loadState = .loaded
            
        } catch {
            
            // Annulée par une nouvelle saisie : pas de fausse erreur
            guard !Task.isCancelled else { return }
            
            loadState = .failed((error as? APIError)?.message ?? APIError.invalidResponse.message)
            
        }
        
    }
    
    //« Annuler » : la recherche est vidée
    func cancelSearch() {
        
        searchText = ""
        scheduleSearch()
        
    }
    
}
