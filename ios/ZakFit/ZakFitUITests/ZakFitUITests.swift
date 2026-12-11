// Aide des tests d'interface : ouvre l'app déjà connectée avec un compte de démo (base de test remplie par seed.sql).
// Prérequis : API lancée sur la base de test (`swift run api serve --env testing`), voir le README.

import Foundation
import XCTest

enum DemoAccount: String {
    
    case kayla = "kayla.stanford@zakfit.app"
    case sam = "sam.petit@zakfit.app"
    case lea = "lea.martin@zakfit.app"
    
    // Mot de passe commun des comptes de démo (README)
    static let password = "ZakFit2026!"
    
}

extension XCTestCase {
    
    //Se connecter à l'API avec un compte de démo, sans passer par l'écran, et renvoyer le jeton
    func demoToken(for account: DemoAccount) async throws -> String {
        
        var request = URLRequest(url: URL(string: "http://localhost:8080/main/auth/login")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["email": account.rawValue, "password": DemoAccount.password])
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let token = json["token"] as? String else {
            
            throw XCTSkip("API de test injoignable ou base de démo vide : lancer l'API sur zakfit_test et charger seed.sql (README).")
            
        }
        
        return token
        
    }
    
    //Lancer l'app avec la session du compte de démo (le jeton est rangé dans le Keychain au lancement, en Debug)
    @MainActor
    func launchLoggedIn(as account: DemoAccount = .kayla) async throws -> XCUIApplication {
        
        let app = XCUIApplication()
        app.launchEnvironment["ZAKFIT_UI_TEST_TOKEN"] = try await demoToken(for: account)
        app.launch()
        
        return app
        
    }
    
}
