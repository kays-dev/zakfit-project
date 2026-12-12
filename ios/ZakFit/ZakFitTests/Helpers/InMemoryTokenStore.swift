// Double du Keychain pour les tests : garde le token en mémoire.

@testable import ZakFit

final class InMemoryTokenStore: TokenStoring {
    
    var token: String?
    
    // Erreur renvoyée à la lecture, pour simuler un Keychain illisible
    var readError: (any Error)?
    
    init(token: String? = nil) {
        
        self.token = token
        
    }
    
    func save(token: String) throws {
        
        self.token = token
        
    }
    
    func readToken() throws -> String {
        
        if let readError { throw readError }
        guard let token else { throw KeychainError.notFound }
        
        return token
        
    }
    
    func deleteToken() throws {
        
        token = nil
        
    }
    
}
