// Double du service des aliments : renvoie les aliments préparés (ou l'erreur) et garde les recherches reçues.

import Foundation
@testable import ZakFit

final class StubFoodService: FoodServicing {
    
    var foods: [FoodResponse] = PreviewFoodService.foods
    var error: (any Error)?
    private(set) var searches: [(text: String, mine: Bool)] = []
    
    func search(_ text: String, mine: Bool) async throws -> [FoodResponse] {
        
        searches.append((text, mine))
        
        if let error { throw error }
        
        return mine ? foods.filter(\.isMine) : foods
        
    }
    
}
