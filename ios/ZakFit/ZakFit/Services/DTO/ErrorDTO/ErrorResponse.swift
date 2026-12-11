// Format des erreurs de l'API : { "error": true, "reason": "…" }.

import Foundation

struct ErrorResponse: Decodable {
    
    let error: Bool
    let reason: String
    
}
