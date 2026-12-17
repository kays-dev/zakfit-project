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
        
        @Test("Aperçu des repas : déplacer une ligne la met dans le repas choisi (créé au besoin), apports au prorata ; le repas de départ garde ses autres lignes")
        func testPreviewMealsKeepMove() async throws {
            
            // Arrange : préparer
            let service = PreviewMealService()
            let breakfast = PreviewMealService.meals[0]
            let banana = breakfast.items[1]
            
            // Act : agir
            // La banane passe au dîner, en 2 pièces (200 kcal la pièce)
            try await service.updateItem(mealID: breakfast.id, foodMeasureID: banana.foodMeasureId, EditMealItemRequest(quantity: 2, foodMeasureId: banana.foodMeasureId, mealType: .dinner))
            let day = try await service.fetchDay(Date(), mealType: nil, minKcal: nil)
            
            // Assert : vérifier
            #expect(day.meals.map(\.mealType) == [.breakfast, .lunch, .dinner])
            #expect(day.meals[2].items.first?.foodName == "Banane" && day.meals[2].total.kcal.rounded() == 400)
            #expect(day.meals[0].items.map(\.foodName) == ["Flocons d'avoine"])
            
        }
        
        @Test("Aperçu des repas : retirer la dernière ligne d'un repas et supprimer un repas changent la journée et son total")
        func testPreviewMealsKeepRemovals() async throws {
            
            // Arrange : préparer
            let service = PreviewMealService()
            let breakfast = PreviewMealService.meals[0]
            
            // Act : agir
            for item in breakfast.items { try await service.removeItem(mealID: breakfast.id, foodMeasureID: item.foodMeasureId) }
            try await service.deleteMeal(PreviewMealService.meals[1].id)
            let day = try await service.fetchDay(Date(), mealType: nil, minKcal: nil)
            
            // Assert : vérifier
            #expect(day.meals.isEmpty)
            #expect(day.total.kcal == 0)
            
        }
        
    }
}
