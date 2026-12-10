// Session de l'app : un token présent dans le Keychain ouvre la barre d'onglets, sinon l'écran de connexion.

import Foundation
import Observation

@MainActor
@Observable
final class SessionStore {
    
    private(set) var isRestoring = true
    private(set) var isLoggedIn = false
    
    // Message à afficher sur l'écran de connexion (session expirée)
    private(set) var errorMessage: String?
    
    private let keychain: any TokenStoring
    
    init(keychain: any TokenStoring) {
        
        self.keychain = keychain
        
    }
    
    // MARK: Restaurer la session au lancement de l'app
    func restoreSession() {
        
        defer {
            
            isRestoring = false
            
        }
        
        // Le profil (F07) vérifiera le token auprès de l'API ; d'ici là, un token présent suffit
        isLoggedIn = (try? keychain.readToken()) != nil
        
    }
    
    // MARK: Session refusée par l'API (401) : le token est déjà effacé par APIClient
    func expireSession() {
        
        isLoggedIn = false
        errorMessage = APIError.badStatus(401).message
        
    }
    
    // MARK: Déconnexion
    func logout() {
        
        try? keychain.deleteToken()
        isLoggedIn = false
        errorMessage = nil
        
    }
    
}
