// Page de résultats renvoyée par GET /main/foods.

import Foundation

struct FoodPage: Decodable {
    
    let items: [FoodResponse]
    
}
