// Tests d'interface de la story ios-calorie-goal-bmr (F11) : Profil → Objectifs → « Automatique » affiche la valeur calculée, non modifiable → « Manuel » rend le champ modifiable ;
// profil incomplet (Léa) : encadré « Mode automatique indisponible » et « Compléter mon profil » qui revient au Profil.

import XCTest

final class UiCalorieGoalBmrTests: XCTestCase {
    
    override func setUpWithError() throws {
        
        continueAfterFailure = false
        
    }
    
    @MainActor
    func testAutomaticModeShowsComputedCalories() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Kayla (profil complet), Objectifs ouvert depuis le Profil
        let app = try await launchLoggedIn(as: .kayla)
        app.buttons["Ouvrir le profil"].tap()
        let goalsRow = app.staticTexts["Objectifs"]
        XCTAssertTrue(goalsRow.waitForExistence(timeout: 10))
        goalsRow.tap()
        XCTAssertTrue(app.buttons["Automatique"].waitForExistence(timeout: 10))
        
        // Act : agir
        app.buttons["Automatique"].tap()
        
        // Assert : vérifier
        // La valeur calculée depuis le profil, dans un champ non modifiable, avec la phrase qui explique le calcul
        let calories = app.textFields["Objectif calorique"]
        XCTAssertTrue(app.staticTexts["Calculé depuis ton profil (âge, taille, poids, activité) et ton objectif de santé, à chaque enregistrement."].waitForExistence(timeout: 10))
        XCTAssertFalse(calories.isEnabled)
        XCTAssertNotNil((calories.value as? String).flatMap(Int.init))
        attach(app, name: "Objectifs · automatique")
        
        // Act : agir
        app.buttons["Manuel"].tap()
        
        // Assert : vérifier
        // Le champ devient modifiable
        XCTAssertTrue(calories.waitForEnabled(timeout: 5))
        
    }
    
    @MainActor
    func testIncompleteProfileShowsBanner() async throws {
        
        // Arrange : préparer
        // L'app ouverte avec la session de Léa (sans date de naissance, taille ni niveau d'activité), Objectifs ouvert
        let app = try await launchLoggedIn(as: .lea)
        app.buttons["Ouvrir le profil"].tap()
        let goalsRow = app.staticTexts["Objectifs"]
        XCTAssertTrue(goalsRow.waitForExistence(timeout: 10))
        goalsRow.tap()
        XCTAssertTrue(app.buttons["Automatique"].waitForExistence(timeout: 10))
        
        // Act : agir
        app.buttons["Automatique"].tap()
        
        // Assert : vérifier
        // Encadré, retour au Profil, phrase pour passer en manuel
        let hint = app.staticTexts["En attendant, passe en mode manuel pour saisir ton objectif."]
        XCTAssertTrue(hint.waitForExistence(timeout: 10))
        // Le bouton de l'écran Objectifs (le Résumé, resté dessous, a le sien dans l'encadré du genre)
        let completeProfile = app.scrollViews.containing(.staticText, identifier: hint.label).buttons["Compléter mon profil"]
        XCTAssertTrue(completeProfile.exists)
        attach(app, name: "Objectifs · profil incomplet")
        
        // Act : agir
        completeProfile.tap()
        
        // Assert : vérifier
        // Retour au Profil
        XCTAssertTrue(goalsRow.waitForExistence(timeout: 5))
        XCTAssertFalse(hint.exists)
        
    }
    
}

extension UiCalorieGoalBmrTests {
    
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
    
    //Attendre que l'élément devienne utilisable
    func waitForEnabled(timeout: TimeInterval) -> Bool {
        
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: self)
        
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
        
    }
    
}
