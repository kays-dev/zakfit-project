// Test d'interface de la story ios-history-period (F20) : onglet Historique de Kayla (semaine, 5 graphiques) → lundi touché sur la courbe → « Mois ».

import XCTest

final class UiHistoryTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testHistoryWeekTouchedDayAndMonth() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla
        let app = try await launchLoggedIn(as: .kayla)
        
        // Act : agir
        app.buttons["Historique"].firstMatch.tap()
        
        // Assert : vérifier
        // La semaine : sections Nutrition et Activité
        let calories = app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Calories consommées'")).firstMatch
        XCTAssertTrue(calories.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Semaine"].isSelected)
        attach(app, name: "Historique · semaine")
        
        // Act : agir
        // Lundi touché sur la courbe des calories (premier jour, à gauche du graphique)
        calories.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 55, dy: 90)).tap()
        
        // Assert : vérifier
        // Les macros du jour, Semaine désélectionnée
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Macros · lundi'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Semaine"].isSelected)
        attach(app, name: "Historique · lundi touché")
        
        // Act : agir
        app.buttons["Mois"].tap()
        
        // Assert : vérifier
        let monthSelected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: app.buttons["Mois"])
        XCTAssertEqual(XCTWaiter().wait(for: [monthSelected], timeout: 5), .completed)
        XCTAssertTrue(calories.waitForExistence(timeout: 10))
        attach(app, name: "Historique · mois")
        
        // Act : agir
        app.swipeUp()
        
        // Assert : vérifier
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Séances par type'")).firstMatch.waitForExistence(timeout: 5))
        attach(app, name: "Historique · mois, activité")
        
    }
    
}

extension UiHistoryTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
