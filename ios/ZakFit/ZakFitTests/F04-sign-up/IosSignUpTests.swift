// Tests de la story ios-sign-up (F04) : contrôle en direct, étapes obligatoires, objectif de départ, e-mail déjà pris, inscription réussie.

import Foundation
import Testing
@testable import ZakFit

@MainActor
@Suite("F04 · ios-sign-up : formulaire d'inscription")
struct IosSignUpTests {
    
    @Test("Un e-mail mal formé, un mot de passe court ou une confirmation différente s'affichent sous le champ quitté et bloquent « Continuer »")
    func testLiveValidationBlocksContinue() {
        
        // Arrange : préparer
        // Identité correcte, mais e-mail, mot de passe et confirmation faux
        let viewModel = makeViewModel()
        viewModel.firstName = "Kayla"
        viewModel.lastName = "Stanford"
        viewModel.email = "kayla@zakfit"
        viewModel.password = "court"
        viewModel.confirmation = "autre"
        
        // Assert : vérifier
        // Pas de message tant que le champ n'est pas quitté, mais le bouton est déjà bloqué
        #expect(viewModel.error(for: .email) == nil)
        #expect(!viewModel.canContinue)
        
        // Act : agir
        // Quitter les trois champs
        viewModel.leave(.email)
        viewModel.leave(.password)
        viewModel.leave(.confirmation)
        
        // Assert : vérifier
        // Un message sous chaque champ
        #expect(viewModel.error(for: .email) == "Indique une adresse e-mail valide.")
        #expect(viewModel.error(for: .password) == "8 caractères au minimum.")
        #expect(viewModel.error(for: .confirmation) == "Les deux mots de passe sont différents.")
        
        // Act : agir
        // Corriger la saisie
        viewModel.email = "kayla@zakfit.app"
        viewModel.password = "MotDePasse2026"
        viewModel.confirmation = "MotDePasse2026"
        
        // Assert : vérifier
        // Plus d'erreur, « Continuer » actif
        #expect(viewModel.error(for: .email) == nil)
        #expect(viewModel.canContinue)
        
    }
    
    @Test("Une étape incomplète garde « Continuer » désactivé, et le retour ne perd pas la saisie")
    func testIncompleteStepBlocksAndBackKeepsInput() async {
        
        // Arrange : préparer
        // « Crée ton compte » rempli, arrivée à l'étape 1
        let viewModel = makeViewModel()
        fillAccount(viewModel)
        await viewModel.next()
        #expect(viewModel.step == 1)
        
        // Assert : vérifier
        // Étape 1 vide : bouton désactivé, et « Continuer » ne fait rien
        #expect(!viewModel.canContinue)
        await viewModel.next()
        #expect(viewModel.step == 1)
        
        // Act : agir
        // Remplir l'étape 1, passer à l'étape 2, puis revenir
        viewModel.birthDate = Calendar.current.date(byAdding: .year, value: -30, to: Date())
        viewModel.heightText = "168"
        await viewModel.next()
        viewModel.back()
        viewModel.back()
        
        // Assert : vérifier
        // Retour sur « Crée ton compte » avec toute la saisie
        #expect(viewModel.step == 0)
        #expect(viewModel.email == "kayla@zakfit.app")
        #expect(viewModel.heightText == "168")
        
    }
    
    @Test("L'étape 5 affiche l'objectif calorique de départ calculé par l'API")
    func testLastStepShowsEstimatedCalories() async {
        
        // Arrange : préparer
        // Toutes les étapes remplies jusqu'à l'objectif
        let viewModel = makeViewModel(goalService: StubGoalService(calories: 2030))
        await fillUntilLastStep(viewModel)
        
        // Act : agir
        // Charger l'estimation (fait par l'écran à l'arrivée sur l'étape 5)
        await viewModel.loadEstimate()
        
        // Assert : vérifier
        // Le chiffre de l'API, et le bouton « Créer mon compte »
        #expect(viewModel.step == 5)
        #expect(viewModel.estimatedCalories == 2030)
        #expect(viewModel.primaryButtonTitle == "Créer mon compte")
        
    }
    
    @Test("Un e-mail déjà utilisé affiche le message de l'API et garde la saisie")
    func testTakenEmailShowsMessageAndKeepsInput() async {
        
        // Arrange : préparer
        // L'API refuse l'e-mail (409)
        let auth = StubAuthService(error: APIError.rejected(409, "Cet e-mail est déjà utilisé."))
        let session = SessionStore(keychain: auth.tokens, service: auth)
        let viewModel = SignUpViewModel(sessionStore: session, goalService: StubGoalService())
        await fillUntilLastStep(viewModel)
        
        // Act : agir
        // Créer le compte
        await viewModel.next()
        
        // Assert : vérifier
        // Message affiché, pas de connexion, saisie gardée
        #expect(viewModel.errorMessage == "Cet e-mail est déjà utilisé.")
        #expect(!session.isLoggedIn)
        #expect(viewModel.email == "kayla@zakfit.app")
        #expect(viewModel.healthGoal == .lose)
        
    }
    
    @Test("« Créer mon compte » envoie toute la saisie, garde le jeton et connecte directement")
    func testSuccessfulSignUpLogsIn() async {
        
        // Arrange : préparer
        let auth = StubAuthService()
        let session = SessionStore(keychain: auth.tokens, service: auth)
        let viewModel = SignUpViewModel(sessionStore: session, goalService: StubGoalService())
        await fillUntilLastStep(viewModel)
        viewModel.targetWeightText = "62,5"
        
        // Act : agir
        await viewModel.next()
        
        // Assert : vérifier
        // Connecté, jeton gardé, requête complète (virgule française comprise)
        #expect(session.isLoggedIn)
        #expect(auth.tokens.token == "jeton-inscription")
        #expect(auth.lastRequest?.heightCm == 168)
        #expect(auth.lastRequest?.targetWeightKg == 62.5)
        #expect(auth.lastRequest?.dietaryRestriction == .vegetarian)
        
    }
    
}

extension IosSignUpTests {
    
    // MARK: - Aides
    
    private func makeViewModel(goalService: StubGoalService? = nil) -> SignUpViewModel {
        
        SignUpViewModel(sessionStore: SessionStore(keychain: InMemoryTokenStore(), service: StubAuthService()), goalService: goalService ?? StubGoalService())
        
    }
    
    private func fillAccount(_ viewModel: SignUpViewModel) {
        
        viewModel.firstName = "Kayla"
        viewModel.lastName = "Stanford"
        viewModel.email = "kayla@zakfit.app"
        viewModel.password = "MotDePasse2026"
        viewModel.confirmation = "MotDePasse2026"
        
    }
    
    //Remplir « Crée ton compte » et les 5 étapes, jusqu'à l'étape 5
    private func fillUntilLastStep(_ viewModel: SignUpViewModel) async {
        
        fillAccount(viewModel)
        await viewModel.next()
        viewModel.birthDate = Calendar.current.date(byAdding: .year, value: -30, to: Date())
        viewModel.heightText = "168"
        await viewModel.next()
        viewModel.weightText = "70"
        await viewModel.next()
        viewModel.activityLevel = .moderate
        await viewModel.next()
        viewModel.dietaryRestriction = .vegetarian
        await viewModel.next()
        viewModel.healthGoal = .lose
        
    }
    
}
