// Test d'interface des stories ios-summary-meals et ios-move-meal-item (F35), avec une capture du menu « + » (ios-add-menu-overlay, testé dans UiUsageFeedbackTests) : un œuf ajouté au petit-déjeuner → Résumé, sa ligne → fiche « Modifier », « Dîner », « Enregistrer » → l'œuf est au dîner → « Retirer » (données remises en état).

import XCTest

final class UiSummaryMealsTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testMoveFoodFromSummary() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla ; « Oeuf, cru » ajouté au petit-déjeuner depuis le menu « + »
        let app = try await launchLoggedIn(as: .kayla)
        app.buttons["Ajouter"].tap()
        let searchFood = app.buttons["Rechercher un aliment"]
        XCTAssertTrue(searchFood.waitForExistence(timeout: 5))
        attach(app, name: "Menu « + » sans voile")
        searchFood.tap()
        let field = app.textFields["Rechercher un aliment"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("oeuf")
        let egg = app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Oeuf, cru, '")).firstMatch
        XCTAssertTrue(egg.waitForExistence(timeout: 10))
        egg.tap()
        XCTAssertTrue(app.staticTexts["Informations nutritionnelles"].waitForExistence(timeout: 5))
        app.buttons["Petit-déj."].tap()
        app.buttons["Ajouter au petit-déjeuner"].tap()
        let done = app.buttons["Terminé · 1 aliment"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()
        // Résumé : la ligne de l'œuf dans la carte du petit-déjeuner
        app.buttons["Résumé"].firstMatch.tap()
        let line = app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Oeuf, cru'")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Ajouter un aliment'")).firstMatch.exists)
        attach(app, name: "Résumé · aliments des repas")
        
        // Act : agir
        // Toucher l'œuf : la fiche « Modifier » s'ouvre avec ses repas ; « Dîner », « Enregistrer »
        line.tap()
        let save = app.buttons["Enregistrer"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Dîner"].exists)
        attach(app, name: "Fiche · modifier, repas")
        app.buttons["Dîner"].tap()
        save.tap()
        
        // Assert : vérifier
        // La fiche se ferme ; la ligne de l'œuf est maintenant sous l'en-tête du dîner et au-dessus de celui de la collation
        XCTAssertTrue(save.waitForNonExistence(timeout: 10))
        let dinner = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Dîner'")).firstMatch
        let snack = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Collation'")).firstMatch
        XCTAssertTrue(dinner.waitForExistence(timeout: 10))
        // D'autres œufs peuvent être notés ailleurs (autres tests) : on cherche celui qui est entre le dîner et la collation
        let eggs = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Oeuf, cru'"))
        let isInDinner: (XCUIElement) -> Bool = { $0.frame.minY > dinner.frame.minY && $0.frame.minY < snack.frame.minY }
        let moved = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in eggs.allElementsBoundByIndex.contains(where: isInDinner) }, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [moved], timeout: 10), .completed)
        attach(app, name: "Résumé · œuf déplacé au dîner")
        
        // Remise en état : la ligne du dîner est retirée depuis sa fiche
        let dinnerEgg = try XCTUnwrap(eggs.allElementsBoundByIndex.first(where: isInDinner))
        dinnerEgg.tap()
        let remove = app.buttons["Retirer"]
        XCTAssertTrue(remove.waitForExistence(timeout: 10))
        remove.tap()
        XCTAssertTrue(remove.waitForNonExistence(timeout: 10))
        
    }
    
}

extension UiSummaryMealsTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
