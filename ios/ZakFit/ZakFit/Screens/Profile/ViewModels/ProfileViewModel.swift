// Profil : chargement, champs modifiables (identité, corps et activité, alimentation), contrôle de l'âge, enregistrement.

import Foundation
import Observation

@MainActor
@Observable
final class ProfileViewModel {
    
    // États de l'écran : chargement, erreur (avec « Réessayer »), contenu
    enum LoadState: Equatable {
        
        case loading
        case failed(String)
        case loaded
        
    }
    
    // MARK: - État
    private(set) var loadState: LoadState = .loading
    private(set) var isSaving = false
    private(set) var failureMessage: String?
    private(set) var confirmationMessage: String?
    private(set) var isDeleting = false
    private(set) var deleteErrorMessage: String?
    
    // MARK: - Données
    private(set) var profile: UserResponse?
    // Calories de l'objectif en cours (ligne « Objectifs »)
    private(set) var goalCalories: Int?
    
    var gender: Gender = .unspecified
    // nil tant que le profil n'a pas de date de naissance (le champ propose alors de la choisir)
    var birthDate: Date?
    var activityLevel: ActivityLevel?
    var healthGoal: HealthGoal?
    var dietaryRestriction: DietaryRestriction = .noRestriction
    var nutritionPlan: NutritionPlan?
    
    // Profil partagé par l'app : lu et modifié par lui seul (ADR-0023)
    private let store: ProfileStore
    private let goalService: (any GoalServicing)?
    
    init(store: ProfileStore, goalService: (any GoalServicing)? = nil) {
        
        self.store = store
        self.goalService = goalService
        
    }
    
    // MARK: - Sortie pour affichage
    
    // Message sous la date de naissance : âge entre 15 et 100 ans (même règle que l'API et l'inscription)
    var birthDateMessage: String? {
        
        guard let birthDate else { return nil }
        
        return BirthDate.message(for: birthDate)
        
    }
    
    // Quelque chose a changé depuis le dernier enregistrement
    var hasChanges: Bool {
        
        guard let profile else { return false }
        
        return makeRequest() != Self.request(from: profile)
        
    }
    
    // Bouton désactivé sans changement, avec une date hors bornes, ou pendant l'envoi (pas de double envoi)
    var canSave: Bool {
        
        !isSaving && hasChanges && birthDateMessage == nil
        
    }
    
    // Nom affiché sur la ligne « Compte »
    var fullName: String {
        
        guard let profile else { return "" }
        
        return "\(profile.firstName) \(profile.lastName)"
        
    }
    
    // Valeur de la ligne « Objectifs » : « 1920 kcal »
    var goalText: String {
        
        goalCalories.map { "\($0) kcal" } ?? ""
        
    }
    
    // Valeurs de la ligne « Mesures » (lecture seule en V1) : « 168 cm · 72 kg »
    var measuresText: String {
        
        let height = profile?.heightCm.map { "\($0) cm" } ?? "— cm"
        let weight = profile?.weightKg.map { "\($0.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "fr_FR")))) kg" } ?? "— kg"
        
        return "\(height) · \(weight)"
        
    }
    
    // MARK: - Intentions
    
    //Charger le profil depuis l'API (le store se rafraîchit pour tous les écrans)
    func load() async {
        
        loadState = .loading
        
        do {
            
            fill(with: try await store.load())
            // L'objectif en cours n'empêche pas d'afficher le profil s'il manque
            goalCalories = try? await goalService?.fetchCurrentGoal().dailyCalories
            loadState = .loaded
            
        } catch let error as APIError {
            
            loadState = .failed(error.message)
            
        } catch {
            
            loadState = .failed(APIError.invalidResponse.message)
            
        }
        
    }
    
    //Choisir la date de naissance : le sélecteur s'ouvre en 2000
    func startBirthDate() {
        
        birthDate = BirthDate.defaultDate()
        
    }
    
    //Supprimer le compte (confirmé par l'alerte) : en cas de succès, la session se ferme ; sinon un message s'affiche
    func deleteAccount(using sessionStore: SessionStore) async {
        
        guard !isDeleting else { return }
        
        isDeleting = true
        deleteErrorMessage = nil
        
        defer { isDeleting = false }
        
        do {
            
            try await sessionStore.deleteAccount()
            
        } catch let error as APIError {
            
            deleteErrorMessage = error.message
            
        } catch {
            
            deleteErrorMessage = APIError.invalidResponse.message
            
        }
        
    }
    
    //Objectif enregistré dans l'écran Objectifs : la ligne « Objectifs » suit
    func goalSaved(_ goal: GoalResponse) {
        
        goalCalories = goal.dailyCalories
        
    }
    
    //Enregistrer les changements : le profil renvoyé par l'API remplace l'affichage et celui du store
    func save() async {
        
        guard canSave else { return }
        
        isSaving = true
        failureMessage = nil
        confirmationMessage = nil
        
        defer { isSaving = false }
        
        do {
            
            fill(with: try await store.update(makeRequest()))
            confirmationMessage = "Profil enregistré."
            
        } catch let error as APIError {
            
            failureMessage = error.message
            
        } catch {
            
            failureMessage = APIError.invalidResponse.message
            
        }
        
    }
    
}

extension ProfileViewModel {
    
    // MARK: - Aides
    
    //Remplir les champs avec le profil reçu
    private func fill(with profile: UserResponse) {
        
        self.profile = profile
        gender = profile.gender
        birthDate = profile.birthDate.map { BirthDate.localDay($0) }
        activityLevel = profile.activityLevel
        healthGoal = profile.healthGoal
        dietaryRestriction = profile.dietaryRestriction
        nutritionPlan = profile.nutritionPlan
        
    }
    
    //Corps envoyé à l'API : la date choisie est envoyée à midi UTC (même jour partout, comme à l'inscription) ; sans date, rien n'est envoyé
    private func makeRequest() -> UpdateProfileRequest {
        
        UpdateProfileRequest(gender: gender, birthDate: birthDate.map(BirthDate.noonUTC), activityLevel: activityLevel, healthGoal: healthGoal, dietaryRestriction: dietaryRestriction, nutritionPlan: nutritionPlan)
        
    }
    
    //Corps qui correspond au profil enregistré (pour savoir si quelque chose a changé)
    private static func request(from profile: UserResponse) -> UpdateProfileRequest {
        
        UpdateProfileRequest(gender: profile.gender, birthDate: profile.birthDate.map { BirthDate.noonUTC(BirthDate.localDay($0)) }, activityLevel: profile.activityLevel, healthGoal: profile.healthGoal, dietaryRestriction: profile.dietaryRestriction, nutritionPlan: profile.nutritionPlan)
        
    }
    
}
