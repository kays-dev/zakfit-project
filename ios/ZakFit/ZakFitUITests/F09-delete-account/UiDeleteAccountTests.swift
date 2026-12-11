// Test d'interface de la story ios-delete-account (F09) : « Supprimer mon compte » demande confirmation ; « Annuler » ne supprime rien.
// La suppression elle-même est prouvée par les tests unitaires et ceux de l'API (supprimer un compte de démo casserait les autres tests).

import XCTest

final class UiDeleteAccountTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testDeleteAsksForConfirmation() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla, Profil ouvert
        let app = try await launchLoggedIn(as: .kayla)
        app.buttons["Ouvrir le profil"].tap()
        let delete = app.buttons["Supprimer mon compte"]
        XCTAssertTrue(delete.waitForExistence(timeout: 10))
        for _ in 0..<5 where !delete.isHittable { app.swipeUp() }
        
        // Act : agir
        delete.tap()
        
        // Assert : vérifier
        // L'alerte explique ce qui sera supprimé
        let alert = app.alerts["Supprimer ton compte ?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Supprimer ton compte"
        attachment.lifetime = .keepAlways
        add(attachment)
        
        // Act : agir
        alert.buttons["Annuler"].tap()
        
        // Assert : vérifier
        // Toujours connecté, sur le Profil
        XCTAssertTrue(alert.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Kayla Stanford"].exists)
        
    }
    
}
