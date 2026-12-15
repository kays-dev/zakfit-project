// Tests de la story ios-profile (F07) : consultation, enregistrement, date hors bornes, erreur de chargement, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F07 · ios-profile : écran Profil", .serialized)
    struct IosProfileTests {
        
        @Test("Le chargement affiche le profil : identité, mesures en lecture seule et choix en français")
        func testLoadFillsProfile() async {
            
            // Arrange : préparer
            let viewModel = ProfileViewModel(store: ProfileStore(service: StubProfileService()))
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            // Contenu affiché, rien à enregistrer tant que rien ne change
            #expect(viewModel.loadState == .loaded)
            #expect(viewModel.fullName == "Kayla Stanford")
            #expect(viewModel.measuresText == "168 cm · 72 kg")
            #expect(viewModel.gender.title == "Femme")
            #expect(viewModel.activityLevel?.title == "Modérée")
            #expect(viewModel.healthGoal?.title == "Perdre du poids")
            #expect(viewModel.nutritionPlan?.title == "Riche en protéines")
            #expect(!viewModel.canSave)
            
        }
        
        @Test("Une modification valide est envoyée, confirmée, et le Profil montre les valeurs enregistrées")
        func testSaveSendsChangesAndConfirms() async throws {
            
            // Arrange : préparer
            let service = StubProfileService()
            let viewModel = ProfileViewModel(store: ProfileStore(service: service))
            await viewModel.load()
            
            // Act : agir
            // Changer le niveau d'activité et retirer l'orientation nutritionnelle
            viewModel.activityLevel = .active
            viewModel.nutritionPlan = nil
            #expect(viewModel.canSave)
            await viewModel.save()
            
            // Assert : vérifier
            // Un seul envoi avec les nouvelles valeurs, confirmation, plus rien à enregistrer
            #expect(service.updateCalls.count == 1)
            #expect(service.updateCalls.first?.activityLevel == .active)
            #expect(service.updateCalls.first?.nutritionPlan == nil)
            #expect(viewModel.confirmationMessage == "Profil enregistré.")
            #expect(viewModel.profile?.activityLevel == .active)
            #expect(!viewModel.canSave)
            
            // L'orientation retirée part bien en JSON à null (absente, l'API n'y toucherait pas)
            let request = try #require(service.updateCalls.first)
            let json = String(decoding: try JSONEncoder().encode(request), as: UTF8.self)
            #expect(json.contains(#""nutritionPlan":null"#))
            
        }
        
        @Test("Une date de naissance hors bornes affiche un message sous le champ et rien n'est envoyé ; un profil sans date reste modifiable")
        func testBirthDateOutOfRangeIsNotSent() async {
            
            // Arrange : préparer
            let service = StubProfileService()
            let viewModel = ProfileViewModel(store: ProfileStore(service: service))
            await viewModel.load()
            
            // Act : agir
            // Une date qui donne 10 ans
            viewModel.birthDate = Calendar.current.date(byAdding: .year, value: -10, to: Date())!
            await viewModel.save()
            
            // Assert : vérifier
            #expect(viewModel.birthDateMessage == "Tu dois avoir entre 15 et 100 ans.")
            #expect(!viewModel.canSave)
            #expect(service.updateCalls.isEmpty)
            
            // Arrange : préparer
            // Un profil sans date de naissance (colonne facultative)
            var withoutBirthDate = PreviewProfileService.kayla
            withoutBirthDate.birthDate = nil
            let otherService = StubProfileService(profile: withoutBirthDate)
            let otherViewModel = ProfileViewModel(store: ProfileStore(service: otherService))
            await otherViewModel.load()
            
            // Act : agir
            otherViewModel.gender = .male
            await otherViewModel.save()
            
            // Assert : vérifier
            // Pas de message, l'enregistrement part sans date
            #expect(otherViewModel.birthDateMessage == nil)
            #expect(otherService.updateCalls.count == 1)
            #expect(otherService.updateCalls.first?.birthDate == nil)
            
        }
        
        @Test("Un profil qui ne se charge pas affiche l'état d'erreur, et « Réessayer » le recharge")
        func testLoadErrorShowsErrorState() async {
            
            // Arrange : préparer
            // L'API ne répond pas
            let service = StubProfileService()
            service.fetchError = APIError.unreachable
            let viewModel = ProfileViewModel(store: ProfileStore(service: service))
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .failed("Une erreur est survenue. Vérifie ta connexion et réessaie."))
            
            // Act : agir
            // L'API répond de nouveau
            service.fetchError = nil
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded)
            
        }
        
        @Test("Une session expirée à l'enregistrement ramène à la connexion (jeton effacé)")
        func testExpiredSessionOnSaveReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, un vrai service du profil sur le faux réseau
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService())
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = ProfileViewModel(store: ProfileStore(service: ProfileService(apiClient: client)))
            StubURLProtocol.result = .success(200)
            StubURLProtocol.body = Data(#"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","firstName":"Kayla","lastName":"Stanford","email":"kayla@zakfit.app","birthDate":"1995-04-12T12:00:00Z","gender":"female","heightCm":168,"weightKg":72,"activityLevel":"moderate","healthGoal":"lose","dietaryRestriction":"no_restriction","nutritionPlan":"high_protein"}"#.utf8)
            await viewModel.load()
            #expect(viewModel.loadState == .loaded)
            
            // Act : agir
            // L'API refuse le jeton à l'enregistrement
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            viewModel.nutritionPlan = nil
            await viewModel.save()
            
            // Assert : vérifier
            // PATCH /main/me avec le jeton et l'orientation à null, puis retour à la connexion
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.httpMethod == "PATCH")
            #expect(request.url?.path == "/main/me")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(!session.isLoggedIn)
            #expect(session.errorMessage == "Ta session a expiré. Reconnecte-toi.")
            #expect(tokens.token == nil)
            
        }
        
    }
}
