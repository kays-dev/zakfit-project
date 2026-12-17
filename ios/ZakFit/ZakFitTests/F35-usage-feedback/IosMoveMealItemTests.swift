// Tests de la story ios-move-meal-item (F35) : repas de la ligne dans la fiche « Modifier », envoi du nouveau repas, autres onglets prévenus, erreur, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F35 · ios-move-meal-item : choisir le repas dans la fiche « Modifier »", .serialized)
    struct IosMoveMealItemTests {
        
        // Samedi 12 décembre 2026, 8 h à Paris
        private let calendar: Calendar = {
            
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            return calendar
            
        }()
        
        private var now: Date {
            
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 8))!
            
        }
        
        @Test("La fiche « Modifier » s'ouvre sur le repas de la ligne ; choisir un autre repas le reporte dans l'aliment choisi")
        func testEditSheetShowsLineMeal() async throws {
            
            // Arrange : préparer
            let line = MealItemResponse(foodMeasureId: piece.id, foodId: egg.id, foodName: egg.name, unit: "piece", gramsPerUnit: 60, quantity: 2, nutrients: .zero)
            
            // Act : agir
            let detail = FoodDetailViewModel(food: egg, item: line, mealType: .lunch, dailyCalories: nil)
            
            // Assert : vérifier
            #expect(detail.mealType == .lunch)
            
            // Act : agir
            detail.mealType = .dinner
            
            // Assert : vérifier
            #expect(detail.makeSelection()?.mealType == .dinner)
            #expect(detail.makeSelection()?.quantity == 2 && detail.makeSelection()?.measure.id == piece.id)
            
        }
        
        @Test("« Enregistrer » envoie le nouveau repas avec la quantité et l'unité, ferme la fiche, prévient les autres onglets une fois et relit la journée")
        func testSaveSendsNewMeal() async throws {
            
            // Arrange : préparer
            let (service, viewModel) = makeViewModel()
            var changes = 0
            viewModel.editor.onChange = { changes += 1 }
            let meal = lunch()
            service.day = day(with: [meal])
            await viewModel.load()
            await viewModel.editor.open(meal.items[0], in: meal)
            
            // Act : agir
            await viewModel.editor.save(SelectedFood(food: egg, measure: piece, quantity: 2, mealType: .dinner))
            
            // Assert : vérifier
            let call = try #require(service.updateCalls.first)
            #expect(call.mealID == meal.id && call.foodMeasureID == piece.id)
            #expect(call.request == EditMealItemRequest(quantity: 2, foodMeasureId: piece.id, mealType: .dinner))
            #expect(viewModel.editor.editing == nil)
            #expect(changes == 1)
            #expect(service.dayCalls.count == 2)
            
        }
        
        @Test("Un retrait ou une suppression de repas préviennent aussi les autres onglets ; un échec ne les prévient pas")
        func testOtherTabsAreNotifiedOnlyOnSuccess() async throws {
            
            // Arrange : préparer
            let (service, viewModel) = makeViewModel()
            var changes = 0
            viewModel.editor.onChange = { changes += 1 }
            let meal = lunch()
            service.day = day(with: [meal])
            await viewModel.load()
            
            // Act : agir
            await viewModel.editor.remove(meal.items[0], from: meal)
            viewModel.askDelete(meal)
            await viewModel.confirmDelete()
            
            // Assert : vérifier
            #expect(changes == 2)
            
            // Arrange : préparer
            service.editError = APIError.unreachable
            
            // Act : agir
            await viewModel.editor.remove(meal.items[0], from: meal)
            
            // Assert : vérifier
            #expect(changes == 2)
            #expect(viewModel.editor.actionError == APIError.unreachable.message)
            
        }
        
        @Test("Un déplacement refusé s'affiche en alerte (message de l'API), la fiche est fermée et la journée relue")
        func testRefusedMoveShowsAlert() async throws {
            
            // Arrange : préparer
            let (service, viewModel) = makeViewModel()
            let meal = lunch()
            service.day = day(with: [meal])
            await viewModel.load()
            await viewModel.editor.open(meal.items[0], in: meal)
            service.editError = APIError.rejected(400, "Erreur lors de l'enregistrement des données.")
            
            // Act : agir
            await viewModel.editor.save(SelectedFood(food: egg, measure: piece, quantity: 2, mealType: .snack))
            
            // Assert : vérifier
            #expect(viewModel.editor.actionError == "Erreur lors de l'enregistrement des données.")
            #expect(viewModel.editor.editing == nil)
            #expect(service.dayCalls.count == 2)
            
        }
        
        @Test("Une session expirée au déplacement ramène à la connexion sans alerte ; le corps porte le nouveau repas")
        func testExpiredSessionOnMove() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service des repas sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = MealsViewModel(service: MealService(apiClient: client), foodService: StubFoodService(), calendar: calendar, now: { now })
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            let meal = lunch()
            viewModel.editor.editing = EditingLine(meal: meal, item: meal.items[0], food: egg)
            
            // Act : agir
            await viewModel.editor.save(SelectedFood(food: egg, measure: piece, quantity: 2, mealType: .dinner))
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // Le corps de la requête est lu par URLProtocol en flux : on vérifie la route, le jeton et la session
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.httpMethod == "PATCH" && request.url?.path == "/main/meals/\(meal.id.uuidString)/items/\(piece.id.uuidString)")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(!session.isLoggedIn)
            #expect(viewModel.editor.actionError == nil)
            
        }
        
    }
}

extension NetworkTests.IosMoveMealItemTests {
    
    //MARK: F35(retours d'usage) helpers
    
    // « Œuf, entier, cuit dur » en pièces de 60 g
    private var egg: FoodResponse { PreviewFoodService.foods[1] }
    private var piece: FoodMeasureResponse { egg.measures.first { $0.unit == "piece" }! }
    
    //Écran Repas sur les doubles des services, au samedi 12 décembre
    private func makeViewModel() -> (StubMealService, MealsViewModel) {
        
        let service = StubMealService()
        
        return (service, MealsViewModel(service: service, foodService: StubFoodService(), calendar: calendar, now: { now }))
        
    }
    
    //Déjeuner de 2 œufs
    private func lunch() -> MealResponse {
        
        MealResponse(id: UUID(), mealType: .lunch, items: [MealItemResponse(foodMeasureId: piece.id, foodId: egg.id, foodName: egg.name, unit: "piece", gramsPerUnit: 60, quantity: 2, nutrients: .zero)], total: .zero)
        
    }
    
    //Journée renvoyée par l'API
    private func day(with meals: [MealResponse]) -> DayMealsResponse {
        
        DayMealsResponse(date: now, meals: meals, total: .zero, burnedKcal: 0, goal: nil, remainingKcal: nil)
        
    }
    
}
