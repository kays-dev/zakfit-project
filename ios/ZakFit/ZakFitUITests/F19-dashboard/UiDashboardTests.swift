// Tests d'interface de la story ios-dashboard (F19) : Résumé de Kayla (cartes du jour, repas, « + Ajouter un aliment » qui ouvre la recherche sur ce repas) ;
// Léa (genre non précisé, sans objectif, sans séance) : encadré « Affine ton objectif » masqué par la croix, anneau en « — », encadré « Aucun objectif calorique » qui ouvre Objectifs, « Rien de noté pour ce jour » dans Activités.

import XCTest

final class UiDashboardTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testSummaryShowsDayAndOpensAddFood() async throws {
        
        // Arrange : préparer
        // L'app ouverte sur le Résumé avec la session de Kayla
        let app = try await launchLoggedIn(as: .kayla)
        
        // Assert : vérifier
        // Bonjour, les trois cartes du jour et les 4 repas
        XCTAssertTrue(app.staticTexts["Bonjour Kayla"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Cette semaine"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Protéines"].exists)
        attach(app, name: "Résumé · Kayla")
        // La carte d'un repas se lit d'un bloc (« Petit-déjeuner, 420 kcal »)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Petit-déjeuner'")).firstMatch.exists)
        
        // Act : agir
        let addLunch = app.buttons["Ajouter un aliment au déjeuner"]
        XCTAssertTrue(addLunch.waitForExistence(timeout: 5))
        addLunch.tap()
        
        // Assert : vérifier
        // La recherche d'aliment s'ouvre
        XCTAssertTrue(app.textFields["Rechercher un aliment"].waitForExistence(timeout: 10))
        
    }
    
    @MainActor
    func testGenderBannerAndNoGoal() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Léa (genre non précisé, aucun objectif)
        let app = try await launchLoggedIn(as: .lea)
        let banner = app.staticTexts["Affine ton objectif"]
        XCTAssertTrue(banner.waitForExistence(timeout: 10))
        // Sans objectif : kcal consommées dans la carte, encadré « Aucun objectif calorique » avec son lien
        XCTAssertTrue(app.staticTexts["Aucun objectif calorique"].exists)
        XCTAssertTrue(app.staticTexts["kcal consommées"].exists)
        // Aucune séance aujourd'hui : la section Activités le dit
        XCTAssertTrue(app.staticTexts["Rien de noté pour ce jour"].exists)
        attach(app, name: "Résumé · Léa (genre non précisé, sans objectif)")
        
        // Act : agir
        app.buttons["Masquer"].tap()
        
        // Assert : vérifier
        // L'encadré disparaît
        XCTAssertTrue(banner.waitForNonExistence(timeout: 5))
        
        // Act : agir
        app.buttons["Définir mon objectif"].tap()
        
        // Assert : vérifier
        // L'écran Objectifs s'ouvre
        XCTAssertTrue(app.buttons["Automatique"].waitForExistence(timeout: 10))
        
    }
    
}

extension UiDashboardTests {
    
    //Joindre une capture de l'écran au rapport de test
    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        
    }
    
}
