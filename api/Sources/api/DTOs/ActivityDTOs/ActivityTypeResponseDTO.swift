// Type d'activité renvoyé à l'app (clé anglaise, traduite par l'app).

import Fluent
import Vapor

struct ActivityTypeResponseDTO: Content {
    
    var id: UUID
    var name: String
    
}

extension ActivityType {
    
    func toDTO() throws -> ActivityTypeResponseDTO {
        
        ActivityTypeResponseDTO(id: try requireID(), name: name)
        
    }
    
}
