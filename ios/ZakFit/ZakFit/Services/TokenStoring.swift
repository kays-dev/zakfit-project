// Ce que l'app attend du stockage du token : le Keychain dans l'app, un double en mémoire dans les tests.

import Foundation

protocol TokenStoring {
    
    func save(token: String) throws
    func readToken() throws -> String
    func deleteToken() throws
    
}
