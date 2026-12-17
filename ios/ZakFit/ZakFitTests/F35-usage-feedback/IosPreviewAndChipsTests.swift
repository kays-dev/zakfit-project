// Tests des stories ios-meal-chip-icons et ios-preview-services (F35) : icônes des capsules de repas, aperçus Xcode qui filtrent et gardent les modifications.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F35 · ios-meal-chip-icons, ios-preview-services : capsules et aperçus", .serialized)
    struct IosPreviewAndChipsTests {
        
        @Test("Les capsules de repas portent l'icône de leur repas ; « Tous » et « > 500 kcal » n'en ont pas")
        func testMealChipIcons() {
            
            // Arrange : préparer
            let filters = MealsViewModel.Filter.allCases
            
            // Act : agir
            let icons = filters.map(\.icon)
            
            // Assert : vérifier
            #expect(icons == [nil, .sunrise, .sun, .moonStar, .cookie, nil])
            
        }
        
        @Test("Aperçu des séances : le type, « ≥ 30 min » et le tri changent la liste")
        func testPreviewActivitiesAreFiltered() async throws {
            
            // Arrange : préparer
            let service = PreviewActivityService()
            let running = PreviewActivityService.types[0]
            
            // Act : agir
            let byType = try await service.fetchActivities(day: Date(), period: .week, typeID: running.id, minDuration: nil, sort: .dateDesc)
            let long = try await service.fetchActivities(day: Date(), period: .week, typeID: nil, minDuration: 45, sort: .duration)
            
            // Assert : vérifier
            #expect(byType.activities.map(\.activityType.id) == [running.id])
            #expect(long.activities.map(\.durationMin) == [60, 45])
            #expect(long.summary.sessions == 2 && long.summary.minutes == 105)
            
        }
        
        @Test("Aperçu des repas : déplacer une ligne la met dans le repas choisi (créé au besoin), retirer la dernière ligne et supprimer un repas changent la journée")
        func testPreviewMealsKeepChanges() async throws {
            
            // Arrange : préparer
            let service = PreviewMealService()
            let breakfast = PreviewMealService.meals[0]
            let banana = breakfast.items[1]
            
            // Act : agir
            // La banane passe au dîner, en 2 pièces
            try await service.updateItem(mealID: breakfast.id, foodMeasureID: banana.foodMeasureId, EditMealItemRequest(quantity: 2, foodMeasureId: banana.foodMeasureId, mealType: .dinner))
            let moved = try await service.fetchDay(Date(), mealType: nil, minKcal: nil)
            
            // Assert : vérifier
            #expect(moved.meals.map(\.mealType) == [.breakfast, .lunch, .dinner])
            #expect(moved.meals[2].items.first?.foodName == "Banane" && moved.meals[2].total.kcal == 400)
            #expect(moved.meals[0].items.map(\.foodName) == ["Flocons d'avoine"])
            
            // Act : agir
            try await service.removeItem(mealID: breakfast.id, foodMeasureID: breakfast.items[0].foodMeasureId)
            try await service.deleteMeal(PreviewMealService.meals[1].id)
            let after = try await service.fetchDay(Date(), mealType: nil, minKcal: nil)
            
            // Assert : vérifier
            #expect(after.meals.map(\.mealType) == [.dinner])
            #expect(after.total.kcal == 400)
            
        }
        
    }
}
