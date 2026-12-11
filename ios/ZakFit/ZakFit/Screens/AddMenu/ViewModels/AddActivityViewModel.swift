// Ajouter une activité, en 2 étapes : le sport (recherche + liste), puis la séance (date, durée, calories facultatives).

import Foundation
import Observation

@MainActor
@Observable
final class AddActivityViewModel {
    
    // Champs contrôlés quand on les quitte (message sous le champ)
    enum Field: Hashable {
        
        case duration, calories
        
    }
    
    // États de la liste des sports : chargement, erreur (avec « Réessayer »), contenu
    enum LoadState: Equatable {
        
        case loading
        case failed(String)
        case loaded
        
    }
    
    static let lastStep = 2
    
    // MARK: - État
    private(set) var step = 1
    private(set) var loadState: LoadState = .loading
    private(set) var touchedFields: Set<Field> = []
    private(set) var isSaving = false
    private(set) var errorMessage: String?
    // Séance enregistrée : l'écran se ferme et l'écran d'origine affiche la confirmation
    private(set) var addedActivity: ActivityResponse?
    
    // MARK: - Données
    private(set) var types: [ActivityTypeResponse] = []
    var searchText = ""
    var selectedType: ActivityTypeResponse?
    var performedAt = Date()
    var durationText = ""
    var caloriesText = ""
    
    private let service: any ActivityServicing
    
    init(service: any ActivityServicing) {
        
        self.service = service
        
    }
    
    // MARK: - Sortie pour affichage
    
    // Sports filtrés par la recherche (sur le libellé français), par ordre alphabétique
    var filteredTypes: [ActivityTypeResponse] {
        
        let query = searchText.trimmingCharacters(in: .whitespaces)
        let sorted = types.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        
        guard !query.isEmpty else { return sorted }
        
        return sorted.filter { $0.title.localizedStandardContains(query) }
        
    }
    
    // Aucun sport renvoyé par l'API : l'écran le dit en une phrase
    var hasNoTypes: Bool {
        
        loadState == .loaded && types.isEmpty
        
    }
    
    // Recherche sans résultat (alors que la liste n'est pas vide)
    var isSearchEmpty: Bool {
        
        loadState == .loaded && !types.isEmpty && filteredTypes.isEmpty
        
    }
    
    //Message sous un champ : seulement une fois le champ quitté, et s'il est faux
    func error(for field: Field) -> String? {
        
        guard touchedFields.contains(field) else { return nil }
        
        return validationMessage(for: field)
        
    }
    
    func isValid(_ field: Field) -> Bool {
        
        validationMessage(for: field) == nil
        
    }
    
    // Étape 1 : un sport choisi ; étape 2 : durée et calories justes, pas d'envoi en cours
    var canContinue: Bool {
        
        switch step {
            
        case 1 : return selectedType != nil
        default : return !isSaving && isValid(.duration) && isValid(.calories)
            
        }
        
    }
    
    var primaryButtonTitle: String {
        
        step == Self.lastStep ? "Enregistrer la séance" : "Continuer"
        
    }
    
    // MARK: - Intentions
    
    func leave(_ field: Field) {
        
        touchedFields.insert(field)
        
    }
    
    //Charger la liste des sports
    func load() async {
        
        loadState = .loading
        
        do {
            
            types = try await service.fetchTypes()
            loadState = .loaded
            
        } catch let error as APIError {
            
            loadState = .failed(error.message)
            
        } catch {
            
            loadState = .failed(APIError.invalidResponse.message)
            
        }
        
    }
    
    func select(_ type: ActivityTypeResponse) {
        
        selectedType = type
        
    }
    
    func back() {
        
        step = max(1, step - 1)
        errorMessage = nil
        
    }
    
    //Bouton principal : étape suivante, ou enregistrement à la dernière étape
    func next() async {
        
        guard canContinue else {
            
            touchedFields = [.duration, .calories]
            return
            
        }
        
        if step < Self.lastStep {
            
            step += 1
            return
            
        }
        
        await save()
        
    }
    
}

extension AddActivityViewModel {
    
    // MARK: - Aides
    
    //Règle de chaque champ (nil = correct) : durée obligatoire 1–1440 min, calories facultatives 0–5000 kcal
    private func validationMessage(for field: Field) -> String? {
        
        switch field {
            
        case .duration :
            return Self.int(durationText).map { (1...1440).contains($0) } == true ? nil : "Indique une durée entre 1 et 1440 minutes."
        case .calories :
            guard !caloriesText.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
            return Self.int(caloriesText).map { (0...5000).contains($0) } == true ? nil : "Entre 0 et 5000 kcal, ou laisse vide."
            
        }
        
    }
    
    //Enregistrer la séance : en cas de succès, l'écran se ferme
    private func save() async {
        
        guard let selectedType, let durationMin = Self.int(durationText) else { return }
        
        isSaving = true
        errorMessage = nil
        
        defer { isSaving = false }
        
        do {
            
            addedActivity = try await service.addActivity(CreateActivityRequest(activityTypeId: selectedType.id, performedAt: min(performedAt, Date()), durationMin: durationMin, burnedCalories: Self.int(caloriesText)))
            
        } catch let error as APIError {
            
            errorMessage = error.message
            
        } catch {
            
            errorMessage = APIError.invalidResponse.message
            
        }
        
    }
    
    private static func int(_ text: String) -> Int? {
        
        Int(text.trimmingCharacters(in: .whitespaces))
        
    }
    
}
