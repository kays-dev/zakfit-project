// Adresse de l'API : en local sur le Mac pendant le développement (lancer l'API depuis api/ avec `swift run api serve`).

import Foundation

enum APIConfig {
    
    static let baseURL = URL(string: "http://127.0.0.1:8080")!
    
}
