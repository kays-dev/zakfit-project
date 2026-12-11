// Ce que l'app attend du service des aliments : le vrai service dans l'app, un double dans les tests.

import Foundation

protocol FoodServicing {
    
    func search(_ text: String, mine: Bool) async throws -> [FoodResponse]
    
}
