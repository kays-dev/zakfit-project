// Test d'interface de la story ios-add-meal-item (F14) : recherche → fiche de l'aliment → cadre et toast → « Terminé ».

import XCTest

final class UiAddMealItemTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testAddFoodToMeal() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla, « Rechercher un aliment » ouvert depuis le menu « + »
        let app = try await launchLoggedIn(as: .kayla)
        app.buttons["Ajouter"].tap()
        let searchFood = app.buttons["Rechercher un aliment"]
        XCTAssertTrue(searchFood.waitForExistence(timeout: 5))
        searchFood.tap()
        let field = app.textFields["Rechercher un aliment"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("oeuf")
        // « Oeuf, cru » exactement (le libellé de la ligne continue par ses kcal), pas un aliment perso qui commence pareil
        let egg = app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Oeuf, cru, '")).firstMatch
        XCTAssertTrue(egg.waitForExistence(timeout: 10))
        
        // Act : agir
        // Ouvrir la fiche, choisir le déjeuner, ajouter
        egg.tap()
        XCTAssertTrue(app.staticTexts["Informations nutritionnelles"].waitForExistence(timeout: 5))
        app.buttons["Déjeuner"].tap()
        attach(app, name: "Fiche d'un aliment")
        app.buttons["Ajouter au déjeuner"].tap()
        
        // Assert : vérifier
        // Retour à la recherche : l'aliment est dans le cadre, le toast propose « Annuler »
        XCTAssertTrue(app.staticTexts["1 aliment sélectionné"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Oeuf, cru ajouté au déjeuner"].exists)
        XCTAssertTrue(app.buttons["Annuler"].exists)
        attach(app, name: "Ajouter un aliment · aliment ajouté")
        
        // Act : agir
        app.buttons["Terminé · 1 aliment"].tap()
        
        // Assert : vérifier
        // La modale se ferme sur la confirmation
        XCTAssertTrue(app.staticTexts["1 aliment ajouté"].waitForExistence(timeout: 10))
        
    }
    
}

extension UiAddMealItemTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
