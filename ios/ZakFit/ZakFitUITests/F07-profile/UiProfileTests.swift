// Test d'interface de la story ios-profile (F07) : depuis le Résumé, le Profil s'ouvre avec ses sections, et « Compte » est en lecture seule.

import XCTest

final class UiProfileTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testProfileShowsSectionsAndReadOnlyAccount() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla (profil complet)
        let app = try await launchLoggedIn(as: .kayla)
        
        // Act : agir
        // Ouvrir le Profil depuis l'avatar du Résumé
        app.buttons["Ouvrir le profil"].tap()
        
        // Assert : vérifier
        // Les trois sections et les valeurs de Kayla
        XCTAssertTrue(app.staticTexts["Profil"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Identité"].exists || app.staticTexts["IDENTITÉ"].exists)
        XCTAssertTrue(app.buttons["Genre"].exists)
        XCTAssertTrue(app.staticTexts["Kayla Stanford"].exists)
        attach(app, name: "Profil")
        
        // Act : agir
        // Ouvrir « Compte »
        app.staticTexts["Kayla Stanford"].tap()
        
        // Assert : vérifier
        // E-mail affiché, champ désactivé
        let email = app.textFields["E-mail"]
        XCTAssertTrue(email.waitForExistence(timeout: 5))
        XCTAssertFalse(email.isEnabled)
        attach(app, name: "Compte")
        
    }
    
}

extension UiProfileTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
