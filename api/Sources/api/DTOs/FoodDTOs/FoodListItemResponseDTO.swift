// Élément des listes fixes de « Créer un aliment » : familles (food_types) et unités (food_units), clé anglaise traduite par l'app.

import Fluent
import Vapor

struct FoodListItemResponseDTO: Content {
    
    var id: UUID
    var name: String
    
}

extension FoodType {
    
    func toDTO() throws -> FoodListItemResponseDTO {
        
        FoodListItemResponseDTO(id: try requireID(), name: name)
        
    }
    
}

extension FoodUnit {
    
    func toDTO() throws -> FoodListItemResponseDTO {
        
        FoodListItemResponseDTO(id: try requireID(), name: name)
        
    }
    
}
