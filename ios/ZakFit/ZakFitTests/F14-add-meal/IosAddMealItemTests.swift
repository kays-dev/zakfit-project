// Tests de la story ios-add-meal-item (F14) : type de repas, apport en direct, ajout et « Terminé », quantité invalide, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F14 · ios-add-meal-item : choisir la quantité et ajouter un aliment", .serialized)
    struct IosAddMealItemTests {
        
        // Œuf, entier, cuit dur : 134 kcal pour 100 g, mesures g et pièce (60 g)
        private let egg = PreviewFoodService.foods[1]
        
        @Test("Le repas proposé est celui reçu (sinon selon l'heure) ; il se change à toute heure et le bouton suit le repas")
        func testMealTypeIsSuggestedAndFree() async throws {
            
            // Arrange : préparer
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            let hours = [8: MealType.breakfast, 12: .lunch, 16: .snack, 21: .dinner]
            let viewModel = FoodDetailViewModel(food: egg, mealType: .lunch, dailyCalories: nil)
            
            // Assert : vérifier
            // Le repas reçu est proposé
            #expect(viewModel.mealType == .lunch && viewModel.addTitle == "Ajouter au déjeuner")
            
            // Act : agir
            viewModel.mealType = .snack
            
            // Assert : vérifier
            for (hour, type) in hours {
                
                let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: hour)))
                #expect(MealType.suggested(at: date, calendar: calendar) == type, "\(hour) h")
                
            }
            #expect(viewModel.addTitle == "Ajouter à la collation")
            #expect(viewModel.makeSelection()?.mealType == .snack)
            
        }
        
        @Test("L'apport se calcule en direct : 100 g par défaut, puis 2 pièces de 60 g = 161 kcal ; l'anneau suit l'objectif du jour")
        func testNutrientsFollowUnitAndQuantity() async throws {
            
            // Arrange : préparer
            let viewModel = FoodDetailViewModel(food: egg, mealType: .lunch, dailyCalories: 1920)
            let piece = try #require(egg.measures.first { $0.unit == "piece" })
            
            // Assert : vérifier
            // Grammes par défaut : 100 g = 134 kcal
            #expect(viewModel.measure.isGrams && viewModel.quantityText == "100")
            #expect(viewModel.kcalText == "134")
            
            // Act : agir
            // Passer en pièces garde le poids (100 g ≈ 1,7 pièce), puis 2 pièces
            viewModel.select(piece)
            #expect(viewModel.quantityText == "1,7")
            viewModel.quantityText = "2"
            
            // Assert : vérifier
            #expect(viewModel.kcalText == "161")
            #expect(viewModel.portionLine == "Pour 2 pièces (120 g) · 134 kcal pour 100 g")
            #expect(abs(viewModel.ringProgress - 160.8 / 1920) < 0.001)
            #expect(viewModel.measures.map(\.unit) == ["g", "piece"])
            
            // Act : agir
            viewModel.increment()
            
            // Assert : vérifier
            #expect(viewModel.quantityText == "3")
            
        }
        
        @Test("Ajouter met l'aliment dans le cadre avec un toast « Annuler » ; « Terminé » envoie chaque aliment au jour de l'iPhone ; une erreur garde les aliments non envoyés")
        func testAddThenFinishSendsEachFood() async throws {
            
            // Arrange : préparer
            let meals = StubMealService()
            let viewModel = AddFoodViewModel(service: StubFoodService(), mealService: meals, goalService: StubGoalService(), mealType: .lunch)
            let detail = FoodDetailViewModel(food: egg, mealType: viewModel.mealType, dailyCalories: nil)
            detail.select(try #require(egg.measures.first { $0.unit == "piece" }))
            detail.quantityText = "2"
            let white = PreviewFoodService.foods[2]
            
            // Act : agir
            viewModel.add(try #require(detail.makeSelection()))
            
            // Assert : vérifier
            #expect(viewModel.selectionTitle == "1 aliment sélectionné" && viewModel.selectionKcalText == "161 kcal")
            #expect(viewModel.toastMessage == "Œuf, entier, cuit dur ajouté au déjeuner")
            #expect(viewModel.selection.first?.detailText == "161 kcal · 2 pièces (120 g)")
            
            // Act : agir
            // « Annuler » retire l'aliment, sans appel à l'API ; on en ajoute deux autres
            viewModel.undoLastAdd()
            #expect(viewModel.selection.isEmpty && meals.addCalls.isEmpty)
            viewModel.add(try #require(detail.makeSelection()))
            viewModel.add(try #require(FoodDetailViewModel(food: white, mealType: .dinner, dailyCalories: nil).makeSelection()))
            #expect(viewModel.finishTitle == "Terminé · 2 aliments")
            #expect(viewModel.requestClose() == false && viewModel.isCloseConfirmationPresented)
            
            // L'API refuse le 2ᵉ envoi : le 1ᵉʳ est parti, le 2ᵉ reste dans le cadre avec le message
            meals.error = APIError.unreachable
            meals.failFrom = 1
            let date = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 12)))
            let failed = await viewModel.finish(on: date)
            
            // Assert : vérifier
            #expect(failed == nil)
            #expect(viewModel.selection.map(\.food.name) == ["Œuf, blanc, cuit"])
            #expect(viewModel.saveError == "1 aliment ajouté, le reste n'a pas été envoyé. Une erreur est survenue. Vérifie ta connexion et réessaie.")
            #expect(meals.addCalls.first == AddMealItemRequest(mealType: .lunch, day: "2026-12-12", foodMeasureId: egg.measures[1].id, quantity: 2))
            
            // Act : agir
            // Nouvel essai : le reste part
            meals.error = nil
            let added = await viewModel.finish(on: date)
            
            // Assert : vérifier
            #expect(added == 1 && viewModel.selection.isEmpty && viewModel.saveError == nil)
            #expect(meals.addCalls.last?.mealType == .dinner && meals.addCalls.last?.quantity == 100)
            
        }
        
        @Test("Une quantité vide, nulle, négative ou illisible affiche un message et bloque l'ajout")
        func testInvalidQuantityBlocksAdd() async throws {
            
            // Arrange : préparer
            let viewModel = FoodDetailViewModel(food: egg, mealType: .lunch, dailyCalories: nil)
            
            for text in ["", "0", "-2", "abc"] {
                
                // Act : agir
                viewModel.quantityText = text
                
                // Assert : vérifier
                #expect(viewModel.quantityError == "Indique une quantité supérieure à 0.", "« \(text) »")
                #expect(!viewModel.canAdd && viewModel.makeSelection() == nil)
                #expect(viewModel.kcalText == "0")
                
            }
            
            // Une décimale avec une virgule est acceptée ; sous un pas, « − » est désactivé
            viewModel.quantityText = "5,5"
            #expect(viewModel.quantityError == nil && viewModel.quantity == 5.5)
            #expect(!viewModel.canDecrement)
            
        }
        
        @Test("Une session expirée sur « Terminé » ramène à la connexion (jeton effacé) et garde les aliments")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service des repas sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = AddFoodViewModel(service: StubFoodService(), mealService: MealService(apiClient: client), goalService: StubGoalService(), mealType: .lunch)
            viewModel.add(try #require(FoodDetailViewModel(food: egg, mealType: .lunch, dailyCalories: nil).makeSelection()))
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            // Act : agir
            let added = await viewModel.finish()
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // POST /main/meals/items avec le jeton, puis retour à la connexion
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.httpMethod == "POST" && request.url?.path == "/main/meals/items")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            // Corps attendu par l'API : mêmes clés, jour de l'iPhone
            let body = try #require(request.httpBodyStream.map(Self.read) ?? request.httpBody)
            let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
            #expect(json["mealType"] as? String == "lunch" && json["quantity"] as? Double == 100)
            #expect(json["foodMeasureId"] as? String == egg.measures[0].id.uuidString)
            #expect((json["day"] as? String)?.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil)
            #expect(added == nil && viewModel.selection.count == 1)
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
        //Lire le corps d'une requête interceptée (URLProtocol le reçoit en flux)
        private static func read(_ stream: InputStream) -> Data {
            
            stream.open()
            defer { stream.close() }
            
            var data = Data()
            var buffer = [UInt8](repeating: 0, count: 1024)
            
            while stream.hasBytesAvailable {
                
                let count = stream.read(&buffer, maxLength: buffer.count)
                guard count > 0 else { break }
                data.append(buffer, count: count)
                
            }
            
            return data
            
        }
        
    }
}
