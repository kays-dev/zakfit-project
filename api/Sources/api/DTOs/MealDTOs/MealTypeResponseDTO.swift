// Type de repas renvoyé à l'app (clé anglaise, traduite par l'app), dans l'ordre de la journée.

import Fluent
import Vapor

struct MealTypeResponseDTO: Content {
    
    var id: UUID
    var name: String
    var mealOrder: Int
    
}

extension MealType {
    
    func toDTO() throws -> MealTypeResponseDTO {
        
        MealTypeResponseDTO(id: try requireID(), name: name, mealOrder: mealOrder)
        
    }
    
}
