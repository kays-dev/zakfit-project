// Élément d'une liste fixe renvoyée par l'API (familles d'aliments) : la clé anglaise, traduite par l'app.

import Foundation

struct FoodListItemResponse: Decodable, Identifiable, Hashable {
    
    let id: UUID
    let name: String
    
}
