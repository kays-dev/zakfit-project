// Tests de la story ios-summary-meals (F35) : aliments de chaque repas dans le Résumé, repas vides, autre jour, toucher un aliment ouvre la fiche « Modifier », envoi et rechargement, erreur.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F35 · ios-summary-meals : aliments des repas dans le Résumé", .serialized)
    struct IosSummaryMealsTests {
        
        // Mercredi 16 décembre 2026, 10 h à Paris
        private static let calendar: Calendar = {
            
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            
            return calendar
            
        }()
        
        private static let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 10))!
        
        @Test("Chaque repas noté porte ses aliments (nom, kcal) et son total ; un repas vide reste affiché en « — », sans ligne")
        func testMealCardsCarryFoods() async throws {
            
            // Arrange : préparer
            let (meals, _, viewModel) = try await makeViewModel()
            meals.day = day(with: [breakfast()])
            
            // Act : agir
            await viewModel.load()
            
            // Assert : vérifier
            #expect(viewModel.mealCards.map(\.mealType) == [.breakfast, .lunch, .dinner, .snack])
            #expect(viewModel.mealCards[0].kcalText == "420")
            #expect(viewModel.mealCards[0].items.map(\.foodName) == ["Flocons d'avoine", "Banane"])
            #expect(viewModel.mealCards[0].items.map(\.nutrients.kcal) == [220, 200])
            #expect(viewModel.mealCards[1].kcalText == nil && viewModel.mealCards[1].items.isEmpty && viewModel.mealCards[1].meal == nil)
            
        }
        
        @Test("Un autre jour de la bande affiche les aliments de ce jour")
        func testOtherDayShowsItsFoods() async throws {
            
            // Arrange : préparer
            let (meals, _, viewModel) = try await makeViewModel()
            meals.day = day(with: [breakfast()])
            await viewModel.load()
            meals.day = day(with: [])
            
            // Act : agir
            await viewModel.select(day: Self.calendar.date(byAdding: .day, value: -1, to: Self.now)!)
            
            // Assert : vérifier
            #expect(meals.dayCalls.last?.day == Self.calendar.date(from: DateComponents(year: 2026, month: 12, day: 15)))
            #expect(viewModel.mealCards.allSatisfy { $0.items.isEmpty })
            
        }
        
        @Test("Toucher un aliment relit l'aliment et ouvre la fiche « Modifier » sur sa ligne et son repas")
        func testTapOpensEditSheet() async throws {
            
            // Arrange : préparer
            let (meals, foods, viewModel) = try await makeViewModel()
            let meal = breakfast()
            meals.day = day(with: [meal])
            await viewModel.load()
            let card = viewModel.mealCards[0]
            
            // Act : agir
            await viewModel.editor.open(card.items[1], in: try #require(card.meal))
            
            // Assert : vérifier
            let line = try #require(viewModel.editor.editing)
            #expect(foods.fetchCalls == [meal.items[1].foodId])
            #expect(line.item.foodName == "Banane" && line.meal.mealType == .breakfast)
            #expect(viewModel.dailyCalories == 1920)
            
        }
        
        @Test("« Enregistrer » depuis le Résumé envoie le changement, prévient les autres onglets et relit le Résumé")
        func testSaveFromSummaryReloads() async throws {
            
            // Arrange : préparer
            let (meals, _, viewModel) = try await makeViewModel()
            var changes = 0
            viewModel.editor.onChange = { changes += 1 }
            let meal = breakfast()
            meals.day = day(with: [meal])
            await viewModel.load()
            await viewModel.editor.open(meal.items[0], in: meal)
            let food = PreviewFoodService.foods[0]
            
            // Act : agir
            await viewModel.editor.save(SelectedFood(food: food, measure: PreviewFoodService.grams, quantity: 80, mealType: .snack))
            
            // Assert : vérifier
            let call = try #require(meals.updateCalls.first)
            #expect(call.mealID == meal.id && call.foodMeasureID == meal.items[0].foodMeasureId)
            #expect(call.request.mealType == .snack && call.request.quantity == 80)
            #expect(changes == 1)
            #expect(meals.dayCalls.count == 2)
            #expect(viewModel.editor.editing == nil)
            
        }
        
        @Test("Un aliment illisible ou un envoi refusé s'affiche en alerte ; le Résumé est relu après l'envoi")
        func testErrorsShowAlert() async throws {
            
            // Arrange : préparer
            let (meals, foods, viewModel) = try await makeViewModel()
            let meal = breakfast()
            meals.day = day(with: [meal])
            await viewModel.load()
            foods.fetchError = APIError.unreachable
            
            // Act : agir
            await viewModel.editor.open(meal.items[0], in: meal)
            
            // Assert : vérifier
            #expect(viewModel.editor.editing == nil)
            #expect(viewModel.editor.actionError == APIError.unreachable.message)
            
            // Arrange : préparer
            viewModel.editor.actionError = nil
            meals.editError = APIError.rejected(400, "Erreur lors de l'enregistrement des données.")
            
            // Act : agir
            await viewModel.editor.remove(meal.items[0], from: meal)
            
            // Assert : vérifier
            #expect(viewModel.editor.actionError == "Erreur lors de l'enregistrement des données.")
            #expect(meals.dayCalls.count == 2)
            
        }
        
    }
}

extension NetworkTests.IosSummaryMealsTests {
    
    //MARK: F35(retours d'usage) helpers
    
    //Résumé de Kayla sur les doubles des services (synthèse des maquettes, objectif de 1920 kcal)
    private func makeViewModel() async throws -> (StubMealService, StubFoodService, SummaryViewModel) {
        
        let profile = StubProfileService()
        let profileStore = ProfileStore(service: profile)
        try await profileStore.load()
        let meals = StubMealService()
        let foods = StubFoodService()
        let viewModel = SummaryViewModel(profileStore: profileStore, profileService: profile, mealService: meals, foodService: foods, activityService: StubActivityService(), defaults: UserDefaults(suiteName: "IosSummaryMealsTests") ?? .standard, calendar: Self.calendar, now: { Self.now })
        
        return (meals, foods, viewModel)
        
    }
    
    //Petit-déjeuner des maquettes : flocons d'avoine et banane, 420 kcal
    private func breakfast() -> MealResponse {
        
        PreviewMealService.meals[0]
        
    }
    
    //Journée renvoyée par l'API
    private func day(with meals: [MealResponse]) -> DayMealsResponse {
        
        DayMealsResponse(date: Self.now, meals: meals, total: .zero, burnedKcal: 0, goal: nil, remainingKcal: nil)
        
    }
    
}
