// Test d'interface de la story ios-goals (F10) : depuis le Profil, la ligne « Objectifs » ouvre l'écran Objectifs avec l'objectif en cours.

import XCTest

final class UiGoalsTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testGoalsScreenOpensFromProfile() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla, Profil ouvert
        let app = try await launchLoggedIn(as: .kayla)
        app.buttons["Ouvrir le profil"].tap()
        let goalsRow = app.staticTexts["Objectifs"]
        XCTAssertTrue(goalsRow.waitForExistence(timeout: 10))
        
        // Act : agir
        goalsRow.tap()
        
        // Assert : vérifier
        // Le choix du mode et les sections de l'objectif en cours
        XCTAssertTrue(app.buttons["Automatique"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Manuel"].exists)
        XCTAssertTrue(app.textFields["Protéines"].exists)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Objectifs"
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
