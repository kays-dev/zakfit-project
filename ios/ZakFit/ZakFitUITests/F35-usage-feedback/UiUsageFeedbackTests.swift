// Tests d'interface des stories ios-add-menu-overlay et ios-delete-meal-button (F35) : le menu « + » se referme en touchant en dehors ;
// aujourd'hui, une carte de repas a « + Ajouter un aliment » et la poubelle « Supprimer le repas », qui supprime le repas après l'alerte.

import XCTest

final class UiUsageFeedbackTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testAddMenuClosesOnTapOutside() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla, le menu « + » ouvert
        let app = try await launchLoggedIn(as: .kayla)
        XCTAssertTrue(app.staticTexts["Bonjour Kayla"].waitForExistence(timeout: 10))
        app.buttons["Ajouter"].tap()
        let searchFood = app.buttons["Rechercher un aliment"]
        XCTAssertTrue(searchFood.waitForExistence(timeout: 5))
        // La page reste visible derrière le menu (pas de voile qui la masque à VoiceOver)
        XCTAssertTrue(app.staticTexts["Bonjour Kayla"].exists)
        
        // Act : agir
        // Toucher en haut de l'écran, en dehors du menu
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
        
        // Assert : vérifier
        XCTAssertTrue(searchFood.waitForNonExistence(timeout: 5))
        
    }
    
    @MainActor
    func testTodayMealCardHasAddAndDelete() async throws {
        
        // Arrange : préparer
        // « Oeuf, cru » ajouté à la collation, puis Repas, filtre « Collation »
        let app = try await launchLoggedIn(as: .kayla)
        app.buttons["Ajouter"].tap()
        let searchFood = app.buttons["Rechercher un aliment"]
        XCTAssertTrue(searchFood.waitForExistence(timeout: 5))
        searchFood.tap()
        let field = app.textFields["Rechercher un aliment"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("oeuf")
        let egg = app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Oeuf, cru, '")).firstMatch
        XCTAssertTrue(egg.waitForExistence(timeout: 10))
        egg.tap()
        XCTAssertTrue(app.staticTexts["Informations nutritionnelles"].waitForExistence(timeout: 5))
        app.buttons["Collation"].tap()
        app.buttons["Ajouter à la collation"].tap()
        let done = app.buttons["Terminé · 1 aliment"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()
        app.buttons["Repas"].firstMatch.tap()
        let snackChip = app.buttons["Collation"].firstMatch
        XCTAssertTrue(snackChip.waitForExistence(timeout: 10))
        snackChip.tap()
        
        // Assert : vérifier
        // Aujourd'hui : l'ajout et la poubelle sur la carte
        XCTAssertTrue(app.buttons["Ajouter un aliment à la collation"].waitForExistence(timeout: 10))
        let delete = app.buttons["Supprimer le repas"].firstMatch
        XCTAssertTrue(delete.exists)
        
        // Act : agir
        // La poubelle, puis « Supprimer » dans l'alerte
        delete.tap()
        let alert = app.alerts["Supprimer ce repas ?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Supprimer"].tap()
        
        // Assert : vérifier
        // La collation n'a plus de repas : le filtre affiche la carte vide
        XCTAssertTrue(app.buttons["Ajouter un aliment à la collation"].waitForNonExistence(timeout: 10))
        
    }
    
}
