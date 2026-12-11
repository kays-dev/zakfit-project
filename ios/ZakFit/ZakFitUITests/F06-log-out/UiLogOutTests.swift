// Test d'interface de la story ios-log-out (F06) : « Se déconnecter » dans le Profil ramène à la connexion, et l'app relancée y reste.

import XCTest

final class UiLogOutTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testLogOutFromProfileReturnsToLogIn() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla, Profil ouvert
        let app = try await launchLoggedIn(as: .kayla)
        app.buttons["Ouvrir le profil"].tap()
        let logOut = app.buttons["Se déconnecter"]
        XCTAssertTrue(logOut.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Kayla Stanford"].exists)
        
        // Act : agir
        // Faire défiler jusqu'au bouton puis se déconnecter
        for _ in 0..<5 where !logOut.isHittable { app.swipeUp() }
        XCTAssertTrue(logOut.isHittable)
        logOut.tap()
        
        // Assert : vérifier
        // Écran de connexion, plus de Profil ni de prénom affiché
        XCTAssertTrue(app.staticTexts["Bon retour"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Kayla Stanford"].exists)
        
        // Act : agir
        // Relancer l'app, sans jeton fourni
        app.terminate()
        let relaunched = XCUIApplication()
        relaunched.launch()
        
        // Assert : vérifier
        // Toujours sur la connexion
        XCTAssertTrue(relaunched.staticTexts["Bon retour"].waitForExistence(timeout: 10))
        
    }
    
}
