// Tests de la story ios-calorie-goal-bmr (F11) : valeur calculée à l'ouverture, profil incomplet, retour au manuel, borne, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F11 · ios-calorie-goal-bmr : mode automatique dans Objectifs", .serialized)
    struct IosCalorieGoalBmrTests {
        
        @Test("En automatique avec un profil complet, la valeur calculée depuis le profil s'affiche dès l'ouverture, non modifiable, et l'objectif s'enregistre")
        func testAutoModeShowsComputedValue() async {
            
            // Arrange : préparer
            // Objectif enregistré à 1 920 kcal, profil qui donne maintenant 1 580 kcal
            let service = StubGoalService()
            service.profileEstimate = GoalEstimateResponse(dailyCalories: 1580, bound: nil)
            let viewModel = GoalsViewModel(service: service)
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(service.estimateCalls == 1)
            #expect(viewModel.caloriesText == "1580" && !viewModel.isCaloriesEditable)
            #expect(!viewModel.isProfileIncomplete && viewModel.boundMessage == nil)
            #expect(viewModel.canSave)
            
            // Act : agir
            await viewModel.save()
            
            // Assert : vérifier
            // Envoyé en automatique, sans calories (l'API les calcule)
            #expect(service.saveCalls.last?.calorieMode == .auto && service.saveCalls.last?.dailyCalories == nil)
            
        }
        
        @Test("Profil incomplet : l'encadré nomme les champs manquants à partir des clés de l'API (une clé inconnue est ignorée), et l'enregistrement en automatique est impossible")
        func testIncompleteProfileListsMissingFields() async {
            
            // Arrange : préparer
            let service = StubGoalService()
            service.estimateError = APIError.incompleteProfile(ProfileField.known(["birthDate", "heightCm", "shoeSize"]), "Calcul automatique impossible, profil incomplet : date de naissance · taille")
            let viewModel = GoalsViewModel(service: service)
            
            // Act : agir
            await viewModel.load()
            await viewModel.save()
            
            // Assert : vérifier
            #expect(viewModel.loadState == .loaded)
            #expect(viewModel.isProfileIncomplete)
            #expect(viewModel.missingFields == [.birthDate, .heightCm])
            #expect(viewModel.missingMessage == "Il manque à ton profil : date de naissance, taille.")
            #expect(!viewModel.canSave && service.saveCalls.isEmpty)
            
            // Arrange : préparer
            // Aucune clé connue : le message de l'API
            service.estimateError = APIError.incompleteProfile([], "Calcul automatique impossible, profil incomplet : pointure")
            
            // Act : agir
            await viewModel.select(.auto)
            
            // Assert : vérifier
            #expect(viewModel.missingMessage == "Calcul automatique impossible, profil incomplet : pointure")
            
        }
        
        @Test("En passant en manuel, l'encadré disparaît et les calories se saisissent entre 800 et 6000 kcal ; revenir en automatique redemande le calcul")
        func testManualModeAllowsEntryWithinBounds() async {
            
            // Arrange : préparer
            let service = StubGoalService()
            service.estimateError = APIError.incompleteProfile([.weightKg], "Calcul automatique impossible, profil incomplet : poids")
            let viewModel = GoalsViewModel(service: service)
            await viewModel.load()
            
            // Act : agir
            await viewModel.select(.manual)
            viewModel.caloriesText = "700"
            viewModel.leave(.calories)
            
            // Assert : vérifier
            #expect(!viewModel.isProfileIncomplete && viewModel.isCaloriesEditable)
            #expect(viewModel.error(for: .calories) == "Entre 800 et 6000 kcal.")
            #expect(!viewModel.canSave)
            
            // Act : agir
            viewModel.caloriesText = "1800"
            await viewModel.save()
            
            // Assert : vérifier
            #expect(service.saveCalls.last?.calorieMode == .manual && service.saveCalls.last?.dailyCalories == 1800)
            
            // Act : agir
            // Profil complété entre-temps, retour en automatique
            service.estimateError = nil
            await viewModel.select(.auto)
            
            // Assert : vérifier
            #expect(service.estimateCalls == 2)
            #expect(viewModel.caloriesText == "1920" && !viewModel.isProfileIncomplete)
            
            // Act : agir
            // Automatique, puis Manuel avant la réponse du calcul
            service.whileEstimating = { viewModel.calorieMode = .manual }
            viewModel.caloriesText = "2200"
            await viewModel.select(.auto)
            
            // Assert : vérifier
            // La réponse arrivée en retard ne remplace pas la saisie
            #expect(viewModel.calorieMode == .manual && viewModel.caloriesText == "2200")
            
        }
        
        @Test("Un calcul ramené à une borne affiche « Ramené à 800 kcal, le minimum conseillé. » (ou le maximum) ; rien en manuel")
        func testBoundIsExplained() async {
            
            // Arrange : préparer
            let service = StubGoalService()
            service.profileEstimate = GoalEstimateResponse(dailyCalories: 800, bound: "min")
            let viewModel = GoalsViewModel(service: service)
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.caloriesText == "800")
            #expect(viewModel.boundMessage == "Ramené à 800 kcal, le minimum conseillé.")
            
            // Act : agir
            service.profileEstimate = GoalEstimateResponse(dailyCalories: 6000, bound: "max")
            await viewModel.select(.auto)
            
            // Assert : vérifier
            #expect(viewModel.boundMessage == "Ramené à 6000 kcal, le maximum conseillé.")
            
            // Act : agir
            await viewModel.select(.manual)
            
            // Assert : vérifier
            #expect(viewModel.boundMessage == nil)
            
        }
        
        @Test("Une session expirée en passant en automatique ramène à la connexion (jeton effacé) ; la demande est GET /main/goals/estimate avec le jeton ; missingFields devient une erreur de profil incomplet ; un profil modifié envoie le jour de l'iPhone")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service des objectifs sur le faux réseau
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let service = GoalService(apiClient: client)
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd"
            
            // Act : agir
            // Profil modifié : le jour de l'iPhone part avec la demande, pour le recalcul de l'objectif automatique
            StubURLProtocol.result = .success(200)
            StubURLProtocol.body = Data("{}".utf8)
            _ = try? await ProfileService(apiClient: client).updateProfile(UpdateProfileRequest(gender: .female, birthDate: nil, activityLevel: .moderate, healthGoal: nil, dietaryRestriction: .noRestriction, nutritionPlan: nil))
            
            // Assert : vérifier
            #expect(StubURLProtocol.lastRequest?.httpMethod == "PATCH" && StubURLProtocol.lastRequest?.url?.path == "/main/me")
            #expect(StubURLProtocol.lastRequest?.url?.query == "date=\(formatter.string(from: Date()))")
            
            // Act : agir
            // Profil incomplet : 400 avec missingFields
            StubURLProtocol.result = .success(400)
            StubURLProtocol.body = Data(#"{"error":true,"reason":"Calcul automatique impossible, profil incomplet : taille","missingFields":["heightCm"]}"#.utf8)
            
            // Assert : vérifier
            await #expect {
                
                try await service.fetchProfileEstimate()
                
            } throws: { error in
                
                guard case APIError.incompleteProfile(let fields, _) = error else { return false }
                return fields == [.heightCm]
                
            }
            
            // Act : agir
            // Passage en automatique alors que la session a expiré (401)
            let viewModel = GoalsViewModel(service: service)
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            await viewModel.select(.auto)
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.httpMethod == "GET" && request.url?.path == "/main/goals/estimate")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
    }
}
