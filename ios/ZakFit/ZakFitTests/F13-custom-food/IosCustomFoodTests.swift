// Tests de la story ios-custom-food (F13) : accès (Créer un aliment, Personnaliser), calcul pour 100 g et aliment personnalisé, total des macros, nom déjà utilisé, session expirée.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F13 · ios-custom-food : créer un aliment", .serialized)
    struct IosCustomFoodTests {
        
        @Test("« Créer un aliment » s'ouvre, puis la fiche de l'aliment créé ; « Personnaliser » ferme la fiche et ouvre Aliment personnalisé")
        func testCreatedFoodOpensItsDetail() async throws {
            
            // Arrange : préparer
            let viewModel = AddFoodViewModel(service: StubFoodService(), mealService: StubMealService(), goalService: StubGoalService())
            let created = PreviewFoodService.foods[0]
            
            // Act : agir
            viewModel.startCreate()
            
            // Assert : vérifier
            #expect(viewModel.isCreatePresented)
            #expect(AddFoodViewModel(service: StubFoodService(), mealService: StubMealService(), goalService: StubGoalService(), isCreatePresented: true).isCreatePresented)
            
            // Act : agir
            // L'aliment est créé, puis la modale se ferme
            viewModel.created(created)
            #expect(!viewModel.isCreatePresented && viewModel.presentedFood == nil)
            viewModel.openCreatedFood()
            
            // Assert : vérifier
            #expect(viewModel.presentedFood == created)
            
            // Act : agir
            // « Personnaliser » sur la fiche d'un aliment Ciqual, puis la fiche se ferme
            let egg = PreviewFoodService.foods[1]
            viewModel.customize(egg)
            #expect(viewModel.presentedFood == nil && viewModel.customFood == nil)
            viewModel.openCustomFood()
            
            // Assert : vérifier
            #expect(viewModel.customFood == egg)
            
            // Act : agir
            // L'aliment personnalisé rejoint le cadre, la modale se ferme
            viewModel.add(SelectedFood(food: created, measure: PreviewFoodService.grams, quantity: 100, mealType: .lunch))
            
            // Assert : vérifier
            #expect(viewModel.customFood == nil && viewModel.selection.count == 1)
            
        }
        
        @Test("Les valeurs sont ramenées à 100 g (étiquette, ingrédients) ; l'aliment personnalisé reprend les valeurs et les portions de l'origine")
        func testValuesArePer100g() async throws {
            
            // Arrange : préparer
            // Étiquette : pour 30 g, 3,5 g de protéines, 19 g de glucides, 2,1 g de lipides, une portion de 30 g
            let service = StubFoodService()
            let label = CreateFoodViewModel(service: service, dailyCalories: 1920)
            label.name = " Muesli matin "
            label.foodType = "breakfast_cereals"
            label.method = .label
            
            // Act : agir
            _ = await label.next()
            label.labelGramsText = "30"
            label.proteinText = "3,5"
            label.carbsText = "19"
            label.fatText = "2,1"
            label.portionText = "30"
            let food = await label.next()
            
            // Assert : vérifier
            // Énergie calculée : 3,5 × 4 + 19 × 4 + 2,1 × 9 = 108,9 kcal pour 30 g = 363 kcal pour 100 g
            #expect(label.computedKcal == 108.9)
            #expect(service.createCalls.first == CreateFoodRequest(name: "Muesli matin", foodType: "breakfast_cereals", kcal100g: 363, protein100g: 11.7, carbs100g: 63.3, fat100g: 7, measures: [CreateFoodMeasure(unit: "serving", grams: 30)]))
            #expect(food?.name == "Muesli matin")
            
            // Arrange : préparer
            // Ingrédients : 100 g d'œuf à 134 kcal + 200 g de blanc à 48 kcal = 230 kcal pour 300 g ; 5 portions
            let recipe = CreateFoodViewModel(service: service, dailyCalories: nil)
            let egg = PreviewFoodService.foods[1], white = PreviewFoodService.foods[2]
            recipe.add(Ingredient(food: egg, measure: PreviewFoodService.grams, quantity: 100))
            recipe.add(Ingredient(food: white, measure: PreviewFoodService.grams, quantity: 200))
            recipe.portionsText = "5"
            
            // Assert : vérifier
            // Poids total pré-rempli avec la somme ; 230 kcal × 100 / 300 = 76,7 ; une portion de 60 g
            #expect(recipe.totalWeight == 300)
            #expect(abs((recipe.per100g?.kcal ?? 0) - 230.0 / 3) < 0.01)
            #expect(recipe.portionGrams == 60)
            #expect(recipe.ingredients.first?.detailText == "100 g · 134 kcal")
            
            // Arrange : préparer
            // Aliment personnalisé pré-rempli avec l'œuf : 2 pièces au dîner, lipides corrigés
            let custom = CustomFoodViewModel(food: egg, mealType: .dinner, dailyCalories: nil, service: service)
            #expect(custom.name == egg.name && custom.kcalText == "134" && custom.carbsText == "0,5")
            custom.name = "Mon œuf dur"
            custom.fatText = "9,6"
            custom.portion.select(try #require(egg.measures.first { $0.unit == "piece" }))
            custom.portion.quantityText = "2"
            
            // Act : agir
            let selected = await custom.add()
            
            // Assert : vérifier
            // Même famille, la portion « pièce » de l'origine ; l'aliment choisi garde l'unité, la quantité et le repas
            #expect(service.createCalls.last == CreateFoodRequest(name: "Mon œuf dur", foodType: "eggs", kcal100g: 134, protein100g: 13, carbs100g: 0.5, fat100g: 9.6, measures: [CreateFoodMeasure(unit: "piece", grams: 60)]))
            #expect(selected?.food.name == "Mon œuf dur" && selected?.measure.unit == "piece" && selected?.quantity == 2 && selected?.mealType == .dinner)
            
        }
        
        @Test("Un total des macros au-delà de 100 g affiche un message et bloque la création")
        func testMacrosOverLimitBlocksCreation() async throws {
            
            // Arrange : préparer
            let service = StubFoodService()
            let viewModel = CreateFoodViewModel(service: service, dailyCalories: nil)
            viewModel.name = "Barre"
            viewModel.foodType = "sweets"
            viewModel.method = .label
            _ = await viewModel.next()
            
            // Act : agir
            viewModel.proteinText = "50"
            viewModel.carbsText = "40"
            viewModel.fatText = "20"
            let food = await viewModel.next()
            
            // Assert : vérifier
            #expect(viewModel.valuesError == "Protéines, glucides et lipides dépassent 100 g pour 100 g : vérifie les valeurs.")
            #expect(!viewModel.canContinue && food == nil)
            #expect(service.createCalls.isEmpty)
            
        }
        
        @Test("Un nom déjà utilisé affiche le message de l'API et garde la saisie")
        func testTakenNameKeepsInput() async throws {
            
            // Arrange : préparer
            let service = StubFoodService()
            service.createError = APIError.rejected(409, "Tu as déjà un aliment avec ce nom.")
            let viewModel = CreateFoodViewModel(service: service, dailyCalories: nil)
            viewModel.name = "Ma compote"
            viewModel.foodType = "fruits"
            viewModel.method = .label
            _ = await viewModel.next()
            viewModel.proteinText = "0,5"
            viewModel.carbsText = "18"
            viewModel.fatText = "0,2"
            
            // Act : agir
            let food = await viewModel.next()
            
            // Assert : vérifier
            #expect(food == nil)
            #expect(viewModel.errorMessage == "Tu as déjà un aliment avec ce nom.")
            #expect(viewModel.step == 2 && viewModel.name == "Ma compote" && viewModel.carbsText == "18")
            
        }
        
        @Test("Une session expirée à la création ramène à la connexion (jeton effacé)")
        func testExpiredSessionReturnsToLogIn() async throws {
            
            // Arrange : préparer
            // Une session ouverte, le vrai service des aliments sur le faux réseau, qui répond 401
            let tokens = InMemoryTokenStore(token: "jeton-expire")
            let session = SessionStore(keychain: tokens, service: StubAuthService(tokens: tokens))
            await session.restoreSession(checkingWith: ProfileStore(service: StubProfileService()))
            let client = APIClient(baseURL: URL(string: "http://test.local")!, keychain: tokens, session: StubURLProtocol.makeSession())
            client.onUnauthorized = { session.expireSession() }
            let viewModel = CreateFoodViewModel(service: FoodService(apiClient: client), dailyCalories: nil)
            viewModel.name = "Ma compote"
            viewModel.foodType = "fruits"
            viewModel.method = .label
            _ = await viewModel.next()
            viewModel.proteinText = "0,5"
            viewModel.carbsText = "18"
            viewModel.fatText = "0,2"
            StubURLProtocol.result = .success(401)
            StubURLProtocol.body = Data("{}".utf8)
            
            // Act : agir
            let food = await viewModel.next()
            StubURLProtocol.result = .success(200)
            
            // Assert : vérifier
            // POST /main/foods avec le jeton, puis retour à la connexion
            let request = try #require(StubURLProtocol.lastRequest)
            #expect(request.httpMethod == "POST" && request.url?.path == "/main/foods")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jeton-expire")
            #expect(food == nil)
            #expect(!session.isLoggedIn)
            #expect(tokens.token == nil)
            
        }
        
    }
}
