// Séance renvoyée par l'API, avec son type.

import Fluent
import Vapor

struct ActivityResponseDTO: Content {
    
    var id: UUID
    var activityType: ActivityTypeResponseDTO
    var performedAt: Date
    var durationMin: Int
    var burnedCalories: Int?
    
}

extension Activity {
    
    func toDTO(type: ActivityType) throws -> ActivityResponseDTO {
        
        ActivityResponseDTO(id: try requireID(), activityType: try type.toDTO(), performedAt: performedAt, durationMin: durationMin, burnedCalories: burnedCalories)
        
    }
    
}
