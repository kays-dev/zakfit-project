// Test d'interface de la story ios-day-meals (F16) : onglet Repas → résumé du jour → filtres → « + Ajouter un aliment » ouvre la recherche sur ce repas.

import XCTest

final class UiDayMealsTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testDayMealsJournal() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla
        let app = try await launchLoggedIn(as: .kayla)
        
        // Act : agir
        app.buttons["Repas"].firstMatch.tap()
        
        // Assert : vérifier
        // Résumé du jour, puces de filtre
        XCTAssertTrue(app.staticTexts["consommées"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["brûlées"].exists)
        XCTAssertTrue(app.buttons["Tous"].exists)
        attach(app, name: "Repas · aujourd'hui")
        
        // Act : agir
        // Filtre « > 500 kcal », puis retour à « Tous »
        app.buttons["> 500 kcal"].tap()
        XCTAssertTrue(app.buttons["> 500 kcal"].waitForSelection(timeout: 5))
        attach(app, name: "Repas · plus de 500 kcal")
        app.buttons["Tous"].tap()
        XCTAssertTrue(app.buttons["Tous"].waitForSelection(timeout: 5))
        
        // Act : agir
        // Modale « Choisir un jour » : la veille, « Voir ce jour », puis « Aujourd'hui »
        app.buttons["Choisir un jour"].tap()
        XCTAssertTrue(app.buttons["Voir ce jour"].waitForExistence(timeout: 5))
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        let dayNumber = Calendar.current.component(.day, from: yesterday)
        
        // Le 1er du mois, la veille est dans le mois précédent
        if Calendar.current.component(.day, from: Date()) == 1 {
            
            app.buttons["Mois précédent"].tap()
            
        }
        
        // « Vendredi 11 décembre, … » ou « Lundi 1er décembre, … »
        let dayButton = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "^\\S+ \(dayNumber)(er)? .*")).firstMatch
        XCTAssertTrue(dayButton.waitForExistence(timeout: 5))
        dayButton.tap()
        attach(app, name: "Repas · choisir un jour")
        app.buttons["Voir ce jour"].tap()
        
        // Assert : vérifier
        // La modale se ferme ; le jour choisi s'affiche sous le titre, avec « Aujourd'hui » pour revenir
        XCTAssertTrue(app.buttons["Voir ce jour"].waitForNonExistence(timeout: 5))
        let today = app.buttons["Aujourd'hui"]
        XCTAssertTrue(today.waitForExistence(timeout: 10))
        attach(app, name: "Repas · la veille")
        today.tap()
        XCTAssertTrue(today.waitForNonExistence(timeout: 10))
        
        // Act : agir
        // « + Ajouter un aliment » d'une carte (ou de la carte vide)
        let add = app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Ajouter un aliment'")).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        
        // Assert : vérifier
        // Ajouter un aliment s'ouvre
        XCTAssertTrue(app.textFields["Rechercher un aliment"].waitForExistence(timeout: 5))
        
    }
    
}

extension UiDayMealsTests {
    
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
    
    //Attendre que la puce soit choisie (trait « sélectionné »)
    func waitForSelection(timeout: TimeInterval) -> Bool {
        
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: self)
        
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
        
    }
    
}
