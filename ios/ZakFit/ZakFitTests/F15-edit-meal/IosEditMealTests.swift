// Tests de la story ios-edit-meal (F15) : toucher une ligne ouvre sa fiche pré-remplie, « Enregistrer » et « Retirer », suppression d'un repas après confirmation, erreurs, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F15 · ios-edit-meal : modifier un repas dans le journal", .serialized)
    struct IosEditMealTests {
        
        // Samedi 12 décembre 2026, 8 h à Paris
        private let calendar: Calendar = {
            
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            return calendar
            
        }()
        
        private var now: Date {
            
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 8))!
            
        }
        
        @Test("Toucher une ligne relit l'aliment et ouvre sa fiche avec l'unité et la quantité de la ligne, même un jour passé (sans ajout) ; une ligne en « 100 g » s'ouvre en grammes")
        func testOpenLinePrefillsFoodDetail() async throws {
            
            // Arrange : préparer
            // Un jour passé : on n'y ajoute rien, on peut y modifier
            let (service, foods, viewModel) = makeViewModel()
            let meal = lunch(quantity: 2)
            service.day = day(with: [meal])
            await viewModel.select(day: calendar.date(byAdding: .day, value: -3, to: now)!)
            
            // Act : agir
            await viewModel.editor.open(meal.items[0], in: meal)
            
            // Assert : vérifier
            #expect(!viewModel.canAdd)
            #expect(foods.fetchCalls == [egg.id])
            let line = try #require(viewModel.editor.editing)
            #expect(line.meal.id == meal.id && line.food.id == egg.id)
            let detail = FoodDetailViewModel(food: line.food, item: line.item, mealType: line.meal.mealType, dailyCalories: viewModel.dailyCalories)
            #expect(detail.measure.id == piece.id && detail.quantityText == "2")
            #expect(detail.kcalText == "161")
            
            // Arrange : préparer
            // Une ligne enregistrée en « 100 g » (absente du menu) : 1,5 × 100 g = 150 g
            let hundred = MealItemResponse(foodMeasureId: UUID(), foodId: egg.id, foodName: egg.name, unit: "100_g", gramsPerUnit: 100, quantity: 1.5, nutrients: .zero)
            
            // Act : agir
            let converted = FoodDetailViewModel(food: egg, item: hundred, mealType: .lunch, dailyCalories: nil)
            
            // Assert : vérifier
            #expect(converted.measure.isGrams && converted.quantityText == "150")
            
        }
        
        @Test("« Enregistrer » envoie la nouvelle quantité et la nouvelle unité de la ligne, ferme la fiche et relit la journée (totaux et restant à jour)")
        func testSaveSendsQuantityAndUnit() async throws {
            
            // Arrange : préparer
            let (service, _, viewModel) = makeViewModel()
            let meal = lunch(quantity: 2)
            service.day = day(with: [meal])
            await viewModel.load()
            await viewModel.editor.open(meal.items[0], in: meal)
            let detail = FoodDetailViewModel(food: egg, item: meal.items[0], mealType: .lunch, dailyCalories: nil)
            // 2 pièces de 60 g passent en grammes (120 g), puis + 10 g
            detail.select(grams)
            detail.increment()
            let selection = try #require(detail.makeSelection())
            service.day = day(with: [lunch(quantity: 3)])
            
            // Act : agir
            await viewModel.editor.save(selection)
            
            // Assert : vérifier
            let call = try #require(service.updateCalls.first)
            #expect(call.mealID == meal.id && call.foodMeasureID == piece.id)
            #expect(call.request == EditMealItemRequest(quantity: 130, foodMeasureId: grams.id, mealType: .lunch))
            #expect(viewModel.editor.editing == nil)
            #expect(service.dayCalls.count == 2)
            #expect(viewModel.meals.first?.items.first?.quantity == 3)
            #expect(viewModel.editor.actionError == nil)
            
        }
        
        @Test("Glisser puis « Retirer », ou « Retirer » dans la fiche, retire la ligne et relit la journée ; un repas vidé disparaît")
        func testRemoveLine() async throws {
            
            // Arrange : préparer
            let (service, _, viewModel) = makeViewModel()
            let meal = lunch(quantity: 2)
            service.day = day(with: [meal])
            await viewModel.load()
            service.day = day(with: [])
            
            // Act : agir
            // Glisser la ligne vers la gauche, « Retirer »
            await viewModel.editor.remove(meal.items[0], from: meal)
            
            // Assert : vérifier
            #expect(service.removeCalls.count == 1)
            #expect(service.removeCalls.first?.mealID == meal.id && service.removeCalls.first?.foodMeasureID == piece.id)
            #expect(viewModel.meals.isEmpty)
            
            // Arrange : préparer
            service.day = day(with: [meal])
            await viewModel.load()
            await viewModel.editor.open(meal.items[0], in: meal)
            
            // Act : agir
            // « Retirer » dans la fiche ouverte
            await viewModel.editor.removeEditing()
            
            // Assert : vérifier
            #expect(service.removeCalls.count == 2)
            #expect(viewModel.editor.editing == nil)
            
        }
        
        @Test("La poubelle d'une carte demande confirmation (« Les 2 aliments du déjeuner seront supprimés. ») ; demander ne supprime rien, ni « Annuler » ; « Supprimer » supprime le repas et relit la journée")
        func testDeleteMealAfterConfirmation() async throws {
            
            // Arrange : préparer
            let (service, _, viewModel) = makeViewModel()
            let meal = MealResponse(id: UUID(), mealType: .lunch, items: [line(quantity: 2), MealItemResponse(foodMeasureId: grams.id, foodId: egg.id, foodName: egg.name, unit: "g", gramsPerUnit: 1, quantity: 30, nutrients: .zero)], total: .zero)
            service.day = day(with: [meal])
            await viewModel.load()
            
            // Act : agir
            viewModel.askDelete(meal)
            
            // Assert : vérifier
            #expect(viewModel.mealToDelete?.id == meal.id)
            #expect(viewModel.deleteMessage(for: meal) == "Les 2 aliments du déjeuner seront supprimés.")
            
            // Act : agir
            // « Annuler » ferme l'alerte sans rien envoyer
            viewModel.mealToDelete = nil
            
            // Assert : vérifier
            #expect(service.deleteCalls.isEmpty)
            
            // Act : agir
            // Un repas d'un seul aliment : « Supprimer »
            let snack = MealResponse(id: UUID(), mealType: .snack, items: [line(quantity: 1)], total: .zero)
            viewModel.askDelete(snack)
            let message = viewModel.deleteMessage(for: snack)
            service.day = day(with: [meal])
            // L'alerte transmet le repas : SwiftUI vide mealToDelete en la fermant, avant l'action
            viewModel.mealToDelete = nil
            await viewModel.confirmDelete(snack)
            
            // Assert : vérifier
            #expect(message == "L'aliment de la collation sera supprimé.")
            #expect(service.deleteCalls == [snack.id])
            #expect(viewModel.mealToDelete == nil)
            #expect(service.dayCalls.count == 2)
            
        }
        
        @Test("Un échec (aliment illisible, modification refusée) s'affiche en alerte et la journée est relue ; une session expirée ramène à la connexion sans alerte (PATCH de la ligne avec le jeton)")
        func testErrorsAndExpiredSession() async throws {
            
            // Arrange : préparer
            let (service, foods, viewModel) = makeViewModel()
            let meal = lunch(quantity: 2)
            service.day = day(with: [meal])
            await viewModel.load()
            foods.fetchError = APIError.unreachable
            
            // Act : agir
            await viewModel.editor.open(meal.items[0], in: meal)
            
            // Assert : vérifier
            #expect(viewModel.editor.editing == nil)
            #expect(viewModel.editor.actionError == APIError.unreachable.message)
            
            // Arrange : préparer
            viewModel.editor.actionError = nil
            service.editError = APIError.rejected(400, "Erreur lors de l'enregistrement des données.")
            
            // Act : agir
            await viewModel.editor.remove(meal.items[0], from: meal)
            
            // Assert : vérifier
            #expect(viewModel.editor.actionError == "Erreur lors de l'enregistrement des données.")
            #expect(service.dayCalls.count == 2)
            
            // Arrange : préparer
            // Une session ouverte, le vrai service des repas sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let expired = MealsViewModel(service: MealService(apiClient: client), foodService: StubFoodService(), calendar: calendar, now: { now })
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            let selection = SelectedFood(food: egg, measure: piece, quantity: 3, mealType: .lunch)
            expired.editor.editing = EditingLine(meal: meal, item: meal.items[0], food: egg)
            
            // Act : agir
            await expired.editor.save(selection)
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.httpMethod == "PATCH" && request.url?.path == "/main/meals/\(meal.id.uuidString)/items/\(piece.id.uuidString)")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            #expect(expired.editor.actionError == nil)
            
        }
        
    }
}

extension NetworkTests.IosEditMealTests {
    
    //MARK: F15(modifier un repas) helpers
    
    // « Œuf, entier, cuit dur » : grammes et pièce de 60 g, 134 kcal pour 100 g
    private var egg: FoodResponse { PreviewFoodService.foods[1] }
    private var grams: FoodMeasureResponse { egg.measures.first { $0.isGrams }! }
    private var piece: FoodMeasureResponse { egg.measures.first { $0.unit == "piece" }! }
    
    //Écran Repas sur les doubles des services, au samedi 12 décembre
    private func makeViewModel() -> (StubMealService, StubFoodService, MealsViewModel) {
        
        let service = StubMealService()
        let foods = StubFoodService()
        
        return (service, foods, MealsViewModel(service: service, foodService: foods, calendar: calendar, now: { now }))
        
    }
    
    //Ligne d'œufs en pièces
    private func line(quantity: Double) -> MealItemResponse {
        
        MealItemResponse(foodMeasureId: piece.id, foodId: egg.id, foodName: egg.name, unit: "piece", gramsPerUnit: 60, quantity: quantity, nutrients: .zero)
        
    }
    
    //Déjeuner d'une ligne d'œufs
    private func lunch(quantity: Double) -> MealResponse {
        
        MealResponse(id: UUID(), mealType: .lunch, items: [line(quantity: quantity)], total: .zero)
        
    }
    
    //Journée renvoyée par l'API, avec un objectif de 1920 kcal
    private func day(with meals: [MealResponse]) -> DayMealsResponse {
        
        DayMealsResponse(date: now, meals: meals, total: .zero, burnedKcal: 0, goal: .init(dailyCalories: 1920, proteinG: nil, carbsG: nil, fatG: nil), remainingKcal: 1920)
        
    }
    
}
