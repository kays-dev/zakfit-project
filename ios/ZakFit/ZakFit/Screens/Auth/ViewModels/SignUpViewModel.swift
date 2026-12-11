// Inscription : saisie de « Crée ton compte » et des 5 étapes de l'onboarding, contrôles en direct, estimation et création du compte.

import Foundation
import Observation

@MainActor
@Observable
final class SignUpViewModel {
    
    // Champs contrôlés en direct (message sous le champ quand on le quitte)
    enum Field: Hashable {
        
        case firstName, lastName, email, password, confirmation, height, weight, targetWeight
        
    }
    
    // MARK: - État
    
    // 0 = « Crée ton compte », 1 à 5 = étapes de l'onboarding
    private(set) var step = 0
    private(set) var touchedFields: Set<Field> = []
    private(set) var isLoading = false
    private(set) var estimatedCalories: Int?
    private(set) var isEstimating = false
    private(set) var estimateErrorMessage: String?
    
    // Erreur de l'API, affichée juste avant le bouton
    private(set) var errorMessage: String?
    
    static let lastStep = 5
    
    // MARK: - Données
    
    var firstName = ""
    var lastName = ""
    var email = ""
    var password = ""
    var confirmation = ""
    var birthDate: Date?
    var heightText = ""
    var weightText = ""
    var targetWeightText = ""
    var activityLevel: ActivityLevel?
    var dietaryRestriction: DietaryRestriction?
    var healthGoal: HealthGoal? {
        
        didSet { estimatedCalories = nil }
        
    }
    
    private let sessionStore: SessionStore
    private let goalService: any GoalServicing
    
    init(sessionStore: SessionStore, goalService: any GoalServicing) {
        
        self.sessionStore = sessionStore
        self.goalService = goalService
        
    }
    
    // MARK: - Sortie pour affichage
    
    //Message sous un champ : seulement une fois le champ quitté, et s'il est faux
    func error(for field: Field) -> String? {
        
        guard touchedFields.contains(field) else { return nil }
        
        return validationMessage(for: field)
        
    }
    
    //Champ rempli et correct (coche de validation)
    func isValid(_ field: Field) -> Bool {
        
        validationMessage(for: field) == nil && !text(for: field).isEmpty
        
    }
    
    // « Continuer » reste désactivé tant que l'étape est incomplète (pas de « passer »)
    var canContinue: Bool {
        
        guard !isLoading else { return false }
        
        switch step {
            
        case 0 : return [Field.firstName, .lastName, .email, .password, .confirmation].allSatisfy { isValid($0) }
        case 1 : return birthDateMessage == nil && birthDate != nil && isValid(.height)
        case 2 : return isValid(.weight) && validationMessage(for: .targetWeight) == nil
        case 3 : return activityLevel != nil
        case 4 : return dietaryRestriction != nil
        default : return healthGoal != nil
            
        }
        
    }
    
    var birthDateMessage: String? {
        
        guard let birthDate else { return nil }
        
        // Même calcul que l'API : âge compté en UTC, date de naissance à midi UTC
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let age = calendar.dateComponents([.year], from: Self.noonUTC(birthDate), to: Date()).year ?? 0
        
        return (15...100).contains(age) ? nil : "Tu dois avoir entre 15 et 100 ans."
        
    }
    
    var primaryButtonTitle: String {
        
        step == Self.lastStep ? "Créer mon compte" : "Continuer"
        
    }
    
    // MARK: - Intentions
    
    //Marquer un champ comme quitté : son message peut s'afficher
    func leave(_ field: Field) {
        
        touchedFields.insert(field)
        
    }
    
    //Passer à l'étape suivante (ou créer le compte à l'étape 5)
    func next() async {
        
        guard canContinue else { return }
        
        errorMessage = nil
        
        if step < Self.lastStep {
            
            step += 1
            
            return
            
        }
        
        await createAccount()
        
    }
    
    //Revenir à l'étape précédente sans perdre la saisie
    func back() {
        
        guard step > 0 else { return }
        
        errorMessage = nil
        step -= 1
        
    }
    
    //Choisir la date de naissance : le sélecteur part de 30 ans
    func startBirthDate() {
        
        birthDate = Calendar.current.date(byAdding: .year, value: -30, to: Date())
        
    }
    
    //Demander à l'API l'objectif calorique de départ (étape 5) : chargement, puis chiffre ou message
    func loadEstimate() async {
        
        guard let request = estimateRequest else { return }
        
        isEstimating = true
        estimateErrorMessage = nil
        
        defer { isEstimating = false }
        
        do {
            
            estimatedCalories = try await goalService.estimate(request)
            
        } catch {
            
            estimatedCalories = nil
            estimateErrorMessage = "Impossible de calculer ton objectif pour l'instant. Tu pourras le voir dans Objectifs."
            
        }
        
    }
    
}

extension SignUpViewModel {
    
    // MARK: - Aides
    
    //Créer le compte : en cas de refus, le message s'affiche et la saisie est gardée
    private func createAccount() async {
        
        guard let request = registerRequest else { return }
        
        isLoading = true
        
        defer { isLoading = false }
        
        do {
            
            try await sessionStore.register(request)
            
        } catch let error as APIError {
            
            errorMessage = error.message
            
        } catch {
            
            errorMessage = APIError.invalidResponse.message
            
        }
        
    }
    
    //Règle de chaque champ (nil = correct)
    private func validationMessage(for field: Field) -> String? {
        
        switch field {
            
        case .firstName : return firstName.isEmpty || firstName.count > 50 ? "Indique ton prénom (50 caractères au maximum)." : nil
        case .lastName : return lastName.isEmpty || lastName.count > 50 ? "Indique ton nom (50 caractères au maximum)." : nil
        case .email : return isEmailFormat(email) ? nil : "Indique une adresse e-mail valide."
        case .password : return password.count >= 8 ? nil : "8 caractères au minimum."
        case .confirmation :
            
            if confirmation.isEmpty { return "Confirme ton mot de passe." }
            
            return confirmation == password ? nil : "Les deux mots de passe sont différents."
        case .height : return heightCm.map { (100...250).contains($0) } == true ? nil : "Entre 100 et 250 cm."
        case .weight : return weightKg.map { (30...300).contains($0) } == true ? nil : "Entre 30 et 300 kg."
        case .targetWeight :
            
            // Facultatif : vide accepté
            guard !targetWeightText.isEmpty else { return nil }
            
            return targetWeightKg.map { (30...300).contains($0) } == true ? nil : "Entre 30 et 300 kg."
            
        }
        
    }
    
    private func text(for field: Field) -> String {
        
        switch field {
            
        case .firstName : firstName
        case .lastName : lastName
        case .email : email
        case .password : password
        case .confirmation : confirmation
        case .height : heightText
        case .weight : weightText
        case .targetWeight : targetWeightText
            
        }
        
    }
    
    private func isEmailFormat(_ value: String) -> Bool {
        
        value.wholeMatch(of: /[^@\s]+@[^@\s]+\.[^@\s]+/) != nil
        
    }
    
    // Les nombres acceptent la virgule française
    private var heightCm: Int? { Int(heightText.trimmingCharacters(in: .whitespaces)) }
    
    private var weightKg: Double? { Self.number(from: weightText) }
    
    private var targetWeightKg: Double? { Self.number(from: targetWeightText) }
    
    //Jour choisi dans le fuseau de l'iPhone, envoyé à midi UTC : l'API et l'app comptent le même âge
    static func noonUTC(_ date: Date) -> Date {
        
        let day = Calendar.current.dateComponents([.year, .month, .day], from: date)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        
        return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? date
        
    }
    
    private static func number(from text: String) -> Double? {
        
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
        
    }
    
    private var estimateRequest: GoalEstimateRequest? {
        
        guard let birthDate, let heightCm, let weightKg, let activityLevel, let healthGoal else { return nil }
        
        return GoalEstimateRequest(birthDate: Self.noonUTC(birthDate), heightCm: heightCm, weightKg: weightKg, activityLevel: activityLevel, healthGoal: healthGoal)
        
    }
    
    private var registerRequest: RegisterRequest? {
        
        guard let birthDate, let heightCm, let weightKg, let activityLevel, let dietaryRestriction, let healthGoal else { return nil }
        
        return RegisterRequest(
            firstName: firstName.trimmingCharacters(in: .whitespaces),
            lastName: lastName.trimmingCharacters(in: .whitespaces),
            email: email.trimmingCharacters(in: .whitespaces),
            password: password,
            birthDate: Self.noonUTC(birthDate),
            heightCm: heightCm,
            weightKg: weightKg,
            activityLevel: activityLevel,
            dietaryRestriction: dietaryRestriction,
            healthGoal: healthGoal,
            targetWeightKg: targetWeightText.isEmpty ? nil : targetWeightKg
        )
        
    }
    
}
