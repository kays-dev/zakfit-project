// Test d'interface de la story ios-add-activity (F17) : menu « + » → sport → séance → la feuille se ferme et une confirmation s'affiche.

import XCTest

final class UiAddActivityTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testAddActivityFromPlusMenu() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla, menu « + » ouvert
        let app = try await launchLoggedIn(as: .kayla)
        app.buttons["Ajouter"].tap()
        let addActivity = app.buttons["Ajouter une activité"]
        XCTAssertTrue(addActivity.waitForExistence(timeout: 5))
        addActivity.tap()
        
        // Act : agir
        // Étape 1 : Course à pied
        let running = app.buttons["Course à pied"]
        XCTAssertTrue(running.waitForExistence(timeout: 10))
        running.tap()
        attach(app, name: "Ajouter une activité · sport")
        app.buttons["Continuer"].tap()
        
        // Étape 2 : 45 min, sans calories
        let duration = app.textFields["Durée"]
        XCTAssertTrue(duration.waitForExistence(timeout: 5))
        duration.tap()
        duration.typeText("45")
        attach(app, name: "Ajouter une activité · séance")
        app.buttons["Enregistrer la séance"].tap()
        
        // Assert : vérifier
        // La feuille est fermée, la confirmation affichée
        XCTAssertTrue(app.staticTexts["Séance ajoutée · Course à pied, 45 min"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Enregistrer la séance"].exists)
        attach(app, name: "Confirmation")
        
    }
    
}

extension UiAddActivityTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
