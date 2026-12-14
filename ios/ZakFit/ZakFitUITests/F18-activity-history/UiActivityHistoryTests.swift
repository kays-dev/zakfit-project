// Test d'interface de la story ios-activity-history (F18) : onglet Activités → carte de la semaine → puce « ≥ 30 min » → modale « Choisir une période » (Mois) → « Aujourd'hui » → « + » ouvre l'ajout d'une séance.

import XCTest

final class UiActivityHistoryTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testActivityHistory() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla
        let app = try await launchLoggedIn(as: .kayla)
        
        // Act : agir
        app.buttons["Activités"].firstMatch.tap()
        
        // Assert : vérifier
        // Carte de la semaine, puces de filtre
        XCTAssertTrue(app.staticTexts["Activité par jour (min)"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Tous types"].exists)
        attach(app, name: "Activités · cette semaine")
        
        // Act : agir
        // « ≥ 30 min », puis retirée
        app.buttons["≥ 30 min"].tap()
        XCTAssertTrue(app.buttons["≥ 30 min"].waitForSelection(timeout: 5))
        attach(app, name: "Activités · 30 min et plus")
        app.buttons["≥ 30 min"].tap()
        
        // Act : agir
        // Modale « Choisir une période » : le mois, puis « Voir cette période »
        app.buttons["Choisir une période"].tap()
        XCTAssertTrue(app.buttons["Voir cette période"].waitForExistence(timeout: 5))
        app.buttons["Mois"].tap()
        XCTAssertTrue(app.buttons["Mois"].waitForSelection(timeout: 5))
        attach(app, name: "Activités · choisir une période")
        app.buttons["Voir cette période"].tap()
        
        // Assert : vérifier
        // La modale se ferme ; « Ce mois-ci » s'affiche sous le titre, avec « Aujourd'hui » pour revenir à la semaine
        XCTAssertTrue(app.buttons["Voir cette période"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Ce mois-ci"].waitForExistence(timeout: 10))
        attach(app, name: "Activités · ce mois-ci")
        app.buttons["Aujourd'hui"].tap()
        XCTAssertTrue(app.staticTexts["Ce mois-ci"].waitForNonExistence(timeout: 10))
        
        // Act : agir
        // « + » de la capsule en haut
        app.buttons["Ajouter une séance"].firstMatch.tap()
        
        // Assert : vérifier
        // L'ajout d'une séance s'ouvre
        XCTAssertTrue(app.textFields["Rechercher un sport"].waitForExistence(timeout: 5))
        
    }
    
}

extension UiActivityHistoryTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}

private extension XCUIElement {
    
    //Attendre que l'élément soit choisi (trait « sélectionné »)
    func waitForSelection(timeout: TimeInterval) -> Bool {
        
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: self)
        
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
        
    }
    
}
