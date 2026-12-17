// Tests de la story ios-calendar-active (F35) : le bouton calendrier de Repas et d'Activités passe en orange quand un autre jour ou une autre période est choisi, comme l'Historique.

import Foundation
import Testing
@testable import ZakFit

extension NetworkTests {
    @MainActor
    @Suite("F35 · ios-calendar-active : calendrier en orange (Repas, Activités)", .serialized)
    struct IosCalendarActiveTests {
        
        // Mercredi 16 décembre 2026, 10 h à Paris
        private let calendar: Calendar = {
            
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            
            return calendar
            
        }()
        
        private var now: Date {
            
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 10))!
            
        }
        
        @Test("Repas : aujourd'hui, calendrier de base ; un autre jour, orange ; « Aujourd'hui », de nouveau de base")
        func testMealsCalendarActive() async throws {
            
            // Arrange : préparer
            let viewModel = MealsViewModel(service: StubMealService(), foodService: StubFoodService(), calendar: calendar, now: { now })
            await viewModel.load()
            
            // Assert : vérifier
            #expect(!viewModel.isCalendarActive)
            
            // Act : agir
            await viewModel.select(day: calendar.date(byAdding: .day, value: -2, to: now)!)
            
            // Assert : vérifier
            #expect(viewModel.isCalendarActive)
            
            // Act : agir
            await viewModel.goToToday()
            
            // Assert : vérifier
            #expect(!viewModel.isCalendarActive)
            
        }
        
        @Test("Activités : la semaine en cours, calendrier de base ; un jour (même aujourd'hui), une autre semaine ou un mois, orange ; « Aujourd'hui », de nouveau de base")
        func testActivitiesCalendarActive() async throws {
            
            // Arrange : préparer
            let viewModel = ActivitiesViewModel(service: StubActivityService(), calendar: calendar, now: { now })
            await viewModel.load()
            
            // Assert : vérifier
            #expect(!viewModel.isCalendarActive)
            
            for (day, period) in [(now, ActivityPeriod.day), (calendar.date(byAdding: .day, value: -7, to: now)!, .week), (now, .month)] {
                
                // Act : agir
                await viewModel.select(day: day, period: period)
                
                // Assert : vérifier
                #expect(viewModel.isCalendarActive, "\(period)")
                
            }
            
            // Act : agir
            await viewModel.goToToday()
            
            // Assert : vérifier
            #expect(!viewModel.isCalendarActive)
            
        }
        
    }
}
