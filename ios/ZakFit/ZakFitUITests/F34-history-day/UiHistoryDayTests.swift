// Test d'interface de la story ios-history-day (F34) : onglet Historique de Kayla → lundi touché → calendrier, « Jour » (le lundi) → calories par repas, minutes par heure → « Cette semaine ».

import XCTest

final class UiHistoryDayTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testHistorySingleDay() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla, sur l'Historique ; lundi touché : le calendrier s'ouvre sur ce jour
        let app = try await launchLoggedIn(as: .kayla)
        app.buttons["Historique"].firstMatch.tap()
        let calories = app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Calories consommées'")).firstMatch
        XCTAssertTrue(calories.waitForExistence(timeout: 10))
        calories.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 55, dy: 90)).tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Macros · lundi'")).firstMatch.waitForExistence(timeout: 5))
        
        // Act : agir
        // Modale « Choisir une période » : le jour, puis « Voir cette période »
        app.buttons["Choisir une période"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Voir cette période"].waitForExistence(timeout: 5))
        app.buttons["Jour"].tap()
        app.buttons["Voir cette période"].tap()
        
        // Assert : vérifier
        // Le lundi en détail : calories par repas, macros du jour, minutes par heure
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Calories par repas'")).firstMatch.waitForExistence(timeout: 10))
        // Sous le titre : « Lundi 14 décembre », ou « Aujourd'hui » si lundi est aujourd'hui
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] 'Lundi' OR label ==[c] \"Aujourd'hui\"")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Macros du jour'")).firstMatch.exists)
        attach(app, name: "Historique · jour seul")
        
        // Act : agir
        app.swipeUp()
        
        // Assert : vérifier
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Minutes par heure'")).firstMatch.waitForExistence(timeout: 5))
        attach(app, name: "Historique · jour seul, activité")
        
        // Act : agir
        app.swipeDown()
        app.buttons["Cette semaine"].tap()
        
        // Assert : vérifier
        XCTAssertTrue(app.staticTexts["Cette semaine"].waitForExistence(timeout: 10))
        
    }
    
}

extension UiHistoryDayTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
