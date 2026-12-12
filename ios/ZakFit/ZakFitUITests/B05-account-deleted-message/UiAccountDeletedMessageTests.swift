// Test d'interface du ticket account-deleted-message (B05) : supprimer son compte ramène à la connexion sans « Session expirée ».
// Le test crée son propre compte jetable (les comptes de démo ne sont jamais supprimés).

import Foundation
import XCTest

final class UiAccountDeletedMessageTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    //Créer un compte jetable auprès de l'API de test et renvoyer son jeton
    private func throwawayToken() async throws -> String {
        
        var request = URLRequest(url: URL(string: "http://localhost:8080/main/auth/register")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "firstName": "Test",
            "lastName": "Suppression",
            "email": "b05-\(UUID().uuidString.prefix(8).lowercased())@zakfit.app",
            "password": DemoAccount.password,
            "birthDate": "1995-06-15T00:00:00Z",
            "heightCm": 170,
            "weightKg": 65,
            "activityLevel": "moderate",
            "dietaryRestriction": "no_restriction",
            "healthGoal": "maintain"
        ])
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard [200, 201].contains((response as? HTTPURLResponse)?.statusCode),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let token = json["token"] as? String else {
            
            throw XCTSkip("API de test injoignable : lancer l'API sur zakfit_test (README).")
            
        }
        
        return token
        
    }
    
    @MainActor
    func testDeleteAccountShowsNoExpiredSession() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session du compte jetable, Profil ouvert
        let app = XCUIApplication()
        app.launchEnvironment["ZAKFIT_UI_TEST_TOKEN"] = try await throwawayToken()
        app.launch()
        app.buttons["Ouvrir le profil"].tap()
        let delete = app.buttons["Supprimer mon compte"]
        XCTAssertTrue(delete.waitForExistence(timeout: 10))
        for _ in 0..<5 where !delete.isHittable { app.swipeUp() }
        
        // Act : agir
        // Supprimer le compte et confirmer
        delete.tap()
        let alert = app.alerts["Supprimer ton compte ?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Supprimer"].tap()
        
        // Assert : vérifier
        // Retour à la connexion, sans bandeau « Session expirée »
        XCTAssertTrue(app.buttons["Se connecter"].waitForExistence(timeout: 10))
        // Le bandeau apparaissait juste après le retour à la connexion : on lui laisse le temps d'arriver
        XCTAssertFalse(app.staticTexts["Session expirée"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Ta session a expiré. Reconnecte-toi."].exists)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Connexion après suppression"
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
