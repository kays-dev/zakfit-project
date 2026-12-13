// Ajouter un aliment : onglets Rechercher / Mes aliments, recherche en direct (2 lettres au moins), fiche de l'aliment, cadre des aliments choisis envoyés sur « Terminé ».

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
    // Fiche ouverte (2ᵉ modale)
    var presentedFood: FoodResponse?
    // Dernier ajout au cadre : toast « … ajouté au déjeuner · Annuler »
    private(set) var lastAdded: SelectedFood?
    var isCloseConfirmationPresented = false
    private(set) var isSaving = false
    private(set) var saveError: String?
    // Créer un aliment ouvert ; l'aliment créé attend la fermeture de la modale pour ouvrir sa fiche
    var isCreatePresented: Bool
    private(set) var createdFood: FoodResponse?
    // Aliment personnalisé ouvert ; l'aliment à personnaliser attend la fermeture de la fiche
    var customFood: FoodResponse?
    private(set) var foodToCustomize: FoodResponse?
    
    // MARK: - Données
    var tab: Tab = .search
    var searchText = ""
    private(set) var results: [FoodResponse] = []
    // Aliments choisis, envoyés à l'API sur « Terminé »
    private(set) var selection: [SelectedFood] = []
    // Objectif du jour : arc de l'anneau des kcal sur la fiche
    private(set) var dailyCalories: Int?
    // Repas proposé sur la fiche : celui de la carte (F16), sinon selon l'heure
    private(set) var mealType: MealType
    
    private let service: any FoodServicing
    private let mealService: any MealServicing
    private let goalService: any GoalServicing
    
    init(service: any FoodServicing, mealService: any MealServicing, goalService: any GoalServicing, mealType: MealType = .suggested(), isCreatePresented: Bool = false) {
        
        self.isCreatePresented = isCreatePresented
        self.service = service
        self.mealService = mealService
        self.goalService = goalService
        self.mealType = mealType
        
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
    
    // En-tête du cadre : « 1 aliment sélectionné », « 2 aliments sélectionnés »
    var selectionTitle: String {
        
        selection.count > 1 ? "\(selection.count) aliments sélectionnés" : "1 aliment sélectionné"
        
    }
    
    var selectionKcalText: String {
        
        "\(Int(selection.map(\.nutrients).reduce(.zero, +).kcal.rounded())) kcal"
        
    }
    
    // « Terminé · 2 aliments »
    var finishTitle: String {
        
        "Terminé · \(selection.count) \(selection.count > 1 ? "aliments" : "aliment")"
        
    }
    
    // Toast après un ajout au cadre
    var toastMessage: String? {
        
        lastAdded.map { "\($0.food.name) ajouté \($0.mealType.destination)" }
        
    }
    
    // Confirmation de la croix : ce qui sera perdu
    var closeMessage: String {
        
        guard selection.count > 1 else {
            
            return "L'aliment sélectionné ne sera pas ajouté \(selection.first?.mealType.destination ?? mealType.destination)."
            
        }
        
        return "Les \(selection.count) aliments sélectionnés ne seront pas ajoutés."
        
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
    
    //Lire l'objectif du jour (anneau de la fiche) ; sans objectif, l'anneau reste vide
    func loadGoal() async {
        
        dailyCalories = try? await goalService.fetchCurrentGoal().dailyCalories
        
    }
    
    //Ouvrir la fiche d'un aliment
    func open(_ food: FoodResponse) {
        
        presentedFood = food
        
    }
    
    //« Personnaliser » : la fiche se ferme, Aliment personnalisé s'ouvrira ensuite
    func customize(_ food: FoodResponse) {
        
        foodToCustomize = food
        presentedFood = nil
        
    }
    
    //Fiche fermée : ouvrir Aliment personnalisé si on l'a demandé
    func openCustomFood() {
        
        guard let foodToCustomize else { return }
        
        self.foodToCustomize = nil
        customFood = foodToCustomize
        
    }
    
    //Ouvrir Créer un aliment
    func startCreate() {
        
        isCreatePresented = true
        
    }
    
    //Aliment créé : la modale se ferme, sa fiche s'ouvrira ensuite
    func created(_ food: FoodResponse) {
        
        createdFood = food
        isCreatePresented = false
        
    }
    
    //Modale Créer un aliment fermée : ouvrir la fiche de l'aliment créé, et le montrer dans Mes aliments
    func openCreatedFood() {
        
        guard let createdFood else { return }
        
        self.createdFood = nil
        presentedFood = createdFood
        
        if tab == .mine { tabChanged() }
        
    }
    
    //Aliment choisi sur la fiche : il rejoint le cadre, la fiche se ferme, le toast propose « Annuler » (4 s)
    func add(_ food: SelectedFood) {
        
        // Un aliment personnalisé vient d'être créé : Mes aliments le montre
        let isNewCustomFood = customFood != nil
        
        selection.append(food)
        mealType = food.mealType
        lastAdded = food
        presentedFood = nil
        customFood = nil
        
        if isNewCustomFood, tab == .mine { tabChanged() }
        
        Task { [weak self] in
            
            try? await Task.sleep(for: .seconds(4))
            if self?.lastAdded == food { self?.lastAdded = nil }
            
        }
        
    }
    
    //« Annuler » du toast : le dernier aliment quitte le cadre, sans appel à l'API
    func undoLastAdd() {
        
        guard let lastAdded else { return }
        
        selection.removeAll { $0.id == lastAdded.id }
        self.lastAdded = nil
        
    }
    
    //Croix : fermer tout de suite si le cadre est vide, sinon demander confirmation
    func requestClose() -> Bool {
        
        guard selection.isEmpty else {
            
            isCloseConfirmationPresented = true
            return false
            
        }
        
        return true
        
    }
    
    //« Terminé » : envoyer chaque aliment au repas du jour ; une erreur garde dans le cadre ceux qui ne sont pas partis
    func finish(on date: Date = Date()) async -> Int? {
        
        guard !isSaving, !selection.isEmpty else { return nil }
        
        isSaving = true
        saveError = nil
        lastAdded = nil
        
        defer { isSaving = false }
        
        let day = Self.dayText(for: date)
        var added = 0
        
        for food in selection {
            
            do {
                
                _ = try await mealService.addItem(food.request(day: day))
                selection.removeAll { $0.id == food.id }
                added += 1
                
            } catch {
                
                let message = (error as? APIError)?.message ?? APIError.invalidResponse.message
                // Échec en cours de route : dire ce qui est déjà parti
                saveError = added == 0 ? message : "\(added) \(added > 1 ? "aliments ajoutés" : "aliment ajouté"), le reste n'a pas été envoyé. \(message)"
                return nil
                
            }
            
        }
        
        return added
        
    }
    
    //Jour de l'iPhone au format de l'API (ADR-0010)
    private static func dayText(for date: Date) -> String {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        
        return formatter.string(from: date)
        
    }
    
}
