// Méthodes HTTP utilisées par APIClient.

import Foundation

enum HTTPMethod: String {
    
    case get
    case post
    case put
    case patch
    case delete
    
    var value: String {
        
        switch self {
            
        case .get : "GET"
        case .post : "POST"
        case .put : "PUT"
        case .patch : "PATCH"
        case .delete : "DELETE"
            
        }
        
    }
    
}
