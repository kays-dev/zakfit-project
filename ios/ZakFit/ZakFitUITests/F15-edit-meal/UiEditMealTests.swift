// Test d'interface de la story ios-edit-meal (F15) : un œuf ajouté à la collation → Repas, « Collation » → fiche de la ligne, « Enregistrer » → poubelle, alerte, « Annuler » → glisser la ligne, « Retirer ».

import XCTest

final class UiEditMealTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testEditAndRemoveMealLine() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla ; « Oeuf, cru » ajouté à la collation depuis le menu « + »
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
        // Repas, filtre « Collation » : la ligne de l'œuf
        app.buttons["Repas"].firstMatch.tap()
        let snackChip = app.buttons["Collation"].firstMatch
        XCTAssertTrue(snackChip.waitForExistence(timeout: 10))
        snackChip.tap()
        let line = app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Oeuf, cru'")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 10))
        
        // Act : agir
        // Toucher la ligne : la fiche s'ouvre en modification ; une portion de plus, « Enregistrer »
        let before = line.label
        line.tap()
        let save = app.buttons["Enregistrer"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Retirer"].exists)
        attach(app, name: "Fiche · modifier une ligne")
        app.buttons["Augmenter la quantité"].tap()
        save.tap()
        
        // Assert : vérifier
        // La fiche se ferme ; la ligne a une autre portion et d'autres kcal
        let updated = app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Oeuf, cru' AND label != %@", before)).firstMatch
        XCTAssertTrue(updated.waitForExistence(timeout: 10))
        XCTAssertFalse(save.exists)
        
        // Act : agir
        // La poubelle de la carte : l'alerte native demande confirmation ; « Annuler » garde le repas
        app.buttons["Supprimer le repas"].firstMatch.tap()
        let alert = app.alerts["Supprimer ce repas ?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        attach(app, name: "Repas · supprimer le repas")
        alert.buttons["Annuler"].tap()
        XCTAssertTrue(line.waitForExistence(timeout: 5))
        
        // Glisser la ligne vers la gauche : « Retirer »
        line.swipeLeft()
        let remove = app.buttons["Retirer"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        attach(app, name: "Repas · ligne glissée")
        remove.tap()
        
        // Assert : vérifier
        // La ligne (et le repas vide) disparaissent
        XCTAssertTrue(line.waitForNonExistence(timeout: 10))
        attach(app, name: "Repas · ligne retirée")
        
    }
    
}

extension UiEditMealTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
