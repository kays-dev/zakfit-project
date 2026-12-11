// Test d'interface de la story ios-food-search (F12) : menu « + » → Rechercher un aliment → résultats en direct.

import XCTest

final class UiFoodSearchTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testSearchShowsResults() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla, « Rechercher un aliment » ouvert depuis le menu « + »
        let app = try await launchLoggedIn(as: .kayla)
        app.buttons["Ajouter"].tap()
        let searchFood = app.buttons["Rechercher un aliment"]
        XCTAssertTrue(searchFood.waitForExistence(timeout: 5))
        searchFood.tap()
        
        // Act : agir
        let field = app.textFields["Rechercher un aliment"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("oeuf")
        
        // Assert : vérifier
        // Le Ciqual de la démo contient « Oeuf, cru »
        // « Oeuf, cru », avec les kcal de sa portion type (1 pièce de 55 g)
        XCTAssertTrue(app.staticTexts["Oeuf, cru"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["77 kcal · 1 pièce (55 g)"].exists)
        XCTAssertTrue(app.staticTexts["Aucun aliment sélectionné"].exists)
        attach(app, name: "Ajouter un aliment · recherche")
        
    }
    
}

extension UiFoodSearchTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
