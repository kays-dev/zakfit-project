// Test d'interface de la story ios-custom-food (F13) : Mes aliments → Créer un aliment depuis une étiquette → fiche de l'aliment créé.

import XCTest

final class UiCustomFoodTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testCreateFoodFromLabel() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla, Ajouter un aliment ouvert sur « Mes aliments »
        let app = try await launchLoggedIn(as: .kayla)
        let name = "Compote test \(Int.random(in: 1000...9999))"
        app.buttons["Ajouter"].tap()
        let searchFood = app.buttons["Rechercher un aliment"]
        XCTAssertTrue(searchFood.waitForExistence(timeout: 5))
        searchFood.tap()
        let mine = app.buttons["Mes aliments"]
        XCTAssertTrue(mine.waitForExistence(timeout: 5))
        mine.tap()
        let create = app.buttons["+ Créer un aliment"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        create.tap()
        
        // Act : agir
        // Étape 1 : nom, famille, « Depuis une étiquette »
        let nameField = app.textFields["Nom"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText(name)
        app.buttons["Famille"].tap()
        let fruits = app.buttons["Fruits"]
        XCTAssertTrue(fruits.waitForExistence(timeout: 5))
        fruits.tap()
        // Ligne de choix : son libellé VoiceOver réunit le titre et la précision
        app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Depuis une étiquette'")).firstMatch.tap()
        attach(app, name: "Créer un aliment · étape 1")
        app.buttons["Continuer"].tap()
        
        // Étape 2 : valeurs pour 100 g de l'étiquette
        for (label, value) in [("Protéines (g)", "1"), ("Glucides (g)", "12"), ("Lipides (g)", "0,5")] {
            
            let field = app.textFields[label]
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            field.tap()
            field.typeText(value)
            
        }
        attach(app, name: "Créer un aliment · étiquette")
        app.buttons["Créer l'aliment"].tap()
        
        // Assert : vérifier
        // La fiche de l'aliment créé s'ouvre pour choisir la quantité
        XCTAssertTrue(app.staticTexts["Informations nutritionnelles"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts[name].exists)
        attach(app, name: "Fiche de l'aliment créé")
        
    }
    
}

extension UiCustomFoodTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
