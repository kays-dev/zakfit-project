// Aliment renvoyé par la recherche : valeurs pour 100 g, famille (pour l'emoji de l'app), source, et s'il appartient à l'utilisateur.

import Fluent
import Vapor

struct FoodResponseDTO: Content {
    
    var id: UUID
    var name: String
    var foodType: String
    var kcal100g: Double
    var protein100g: Double
    var carbs100g: Double
    var fat100g: Double
    var source: FoodSource
    var isMine: Bool
    
}

extension Food {
    
    // L'aliment est « à moi » s'il a été créé par l'utilisateur du jeton
    func toDTO(for userID: UUID) throws -> FoodResponseDTO {
        
        FoodResponseDTO(
            id: try requireID(),
            name: name,
            foodType: foodType.name,
            kcal100g: kcal100g,
            protein100g: protein100g,
            carbs100g: carbs100g,
            fat100g: fat100g,
            source: source,
            isMine: $user.id == userID
        )
        
    }
    
}
