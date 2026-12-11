// Objectifs : chargement de l'objectif en cours, champs (calories, macros, activité de la semaine, poids visé), contrôle des bornes, enregistrement.

import Foundation
import Observation

@MainActor
@Observable
final class GoalsViewModel {
    
    // Champs contrôlés quand on les quitte (message sous le champ)
    enum Field: Hashable, CaseIterable {
        
        case calories, protein, carbs, fat, sessions, minutes, burned, targetWeight
        
    }
    
    // États de l'écran : chargement, erreur (avec « Réessayer »), contenu
    enum LoadState: Equatable {
        
        case loading
        case failed(String)
        case loaded
        
    }
    
    // MARK: - État
    private(set) var loadState: LoadState = .loading
    private(set) var isSaving = false
    private(set) var touchedFields: Set<Field> = []
    private(set) var failureMessage: String?
    private(set) var confirmationMessage: String?
    // Pas encore d'objectif : l'écran invite à en choisir un
    private(set) var isEmpty = false
    
    // MARK: - Données
    private(set) var goal: GoalResponse?
    
    var calorieMode: CalorieMode = .auto
    var caloriesText = ""
    var proteinText = ""
    var carbsText = ""
    var fatText = ""
    var sessionsText = ""
    var minutesText = ""
    var burnedText = ""
    var targetWeightText = ""
    
    private let service: any GoalServicing
    
    init(service: any GoalServicing) {
        
        self.service = service
        
    }
    
    // MARK: - Sortie pour affichage
    
    //Message sous un champ : seulement une fois le champ quitté, et s'il est faux
    func error(for field: Field) -> String? {
        
        guard touchedFields.contains(field) else { return nil }
        
        return validationMessage(for: field)
        
    }
    
    func isValid(_ field: Field) -> Bool {
        
        validationMessage(for: field) == nil
        
    }
    
    // En automatique, les calories sont calculées par l'API : champ en lecture seule
    var isCaloriesEditable: Bool {
        
        calorieMode == .manual
        
    }
    
    // Envoi seulement si tous les champs sont justes, et pas pendant un envoi (pas de double envoi)
    var canSave: Bool {
        
        !isSaving && Field.allCases.allSatisfy(isValid)
        
    }
    
    // MARK: - Intentions
    
    func leave(_ field: Field) {
        
        touchedFields.insert(field)
        
    }
    
    //Charger l'objectif en cours
    func load() async {
        
        loadState = .loading
        
        do {
            
            fill(with: try await service.fetchCurrentGoal())
            isEmpty = false
            loadState = .loaded
            
        } catch APIError.badStatus(404) {
            
            // Aucun objectif encore : champs vides, mode automatique
            isEmpty = true
            loadState = .loaded
            
        } catch let error as APIError {
            
            loadState = .failed(error.message)
            
        } catch {
            
            loadState = .failed(APIError.invalidResponse.message)
            
        }
        
    }
    
    //Enregistrer l'objectif du jour : l'objectif renvoyé par l'API remplace l'affichage
    func save() async {
        
        // Tous les champs faux affichent leur message
        touchedFields = Set(Field.allCases)
        
        guard canSave else { return }
        
        isSaving = true
        failureMessage = nil
        confirmationMessage = nil
        
        defer { isSaving = false }
        
        do {
            
            fill(with: try await service.saveGoal(makeRequest()))
            isEmpty = false
            touchedFields = []
            confirmationMessage = "Objectifs enregistrés."
            
        } catch let error as APIError {
            
            failureMessage = error.message
            
        } catch {
            
            failureMessage = APIError.invalidResponse.message
            
        }
        
    }
    
}

extension GoalsViewModel {
    
    // MARK: - Aides
    
    //Bornes du dictionnaire (mêmes que l'API) ; un champ facultatif peut rester vide
    private func validationMessage(for field: Field) -> String? {
        
        switch field {
            
        case .calories :
            guard isCaloriesEditable else { return nil }
            return Self.int(caloriesText).map { (800...6000).contains($0) } == true ? nil : "Entre 800 et 6000 kcal."
        case .protein : return Self.check(proteinText, in: 0...1000, message: "Entre 0 et 1000 g.")
        case .carbs : return Self.check(carbsText, in: 0...1000, message: "Entre 0 et 1000 g.")
        case .fat : return Self.check(fatText, in: 0...1000, message: "Entre 0 et 1000 g.")
        case .sessions : return Self.check(sessionsText, in: 0...21, message: "Entre 0 et 21 séances.")
        case .minutes : return Self.check(minutesText, in: 0...10080, message: "Entre 0 et 10080 minutes.")
        case .burned : return Self.check(burnedText, in: 0...20000, message: "Entre 0 et 20000 kcal.")
        case .targetWeight :
            guard !targetWeightText.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
            return Self.number(targetWeightText).map { (30...300).contains($0) } == true ? nil : "Entre 30 et 300 kg."
            
        }
        
    }
    
    //Remplir les champs avec l'objectif reçu
    private func fill(with goal: GoalResponse) {
        
        self.goal = goal
        calorieMode = goal.calorieMode
        caloriesText = String(goal.dailyCalories)
        proteinText = goal.proteinG.map(String.init) ?? ""
        carbsText = goal.carbsG.map(String.init) ?? ""
        fatText = goal.fatG.map(String.init) ?? ""
        sessionsText = goal.weeklySessions.map(String.init) ?? ""
        minutesText = goal.weeklyActiveMinutes.map(String.init) ?? ""
        burnedText = goal.weeklyBurnedCalories.map(String.init) ?? ""
        targetWeightText = goal.targetWeightKg.map { $0.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "fr_FR"))) } ?? ""
        
    }
    
    //Corps envoyé : l'objectif s'applique à partir d'aujourd'hui (jour de l'iPhone à midi UTC)
    private func makeRequest() -> CreateGoalRequest {
        
        CreateGoalRequest(
            startDate: BirthDate.noonUTC(Date()),
            calorieMode: calorieMode,
            dailyCalories: isCaloriesEditable ? Self.int(caloriesText) : nil,
            proteinG: Self.int(proteinText),
            carbsG: Self.int(carbsText),
            fatG: Self.int(fatText),
            weeklySessions: Self.int(sessionsText),
            weeklyBurnedCalories: Self.int(burnedText),
            weeklyActiveMinutes: Self.int(minutesText),
            targetWeightKg: Self.number(targetWeightText)
        )
        
    }
    
    //Champ facultatif : vide, ou entier dans les bornes
    private static func check(_ text: String, in range: ClosedRange<Int>, message: String) -> String? {
        
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        
        return int(text).map { range.contains($0) } == true ? nil : message
        
    }
    
    private static func int(_ text: String) -> Int? {
        
        Int(text.trimmingCharacters(in: .whitespaces))
        
    }
    
    // Les nombres acceptent la virgule française
    private static func number(_ text: String) -> Double? {
        
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
        
    }
    
}
