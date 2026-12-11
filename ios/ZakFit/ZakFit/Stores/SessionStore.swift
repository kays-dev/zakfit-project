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
    private let service: any AuthServicing
    
    init(keychain: any TokenStoring, service: any AuthServicing) {
        
        self.keychain = keychain
        self.service = service
        
    }
    
    // MARK: Restaurer la session au lancement de l'app (un token présent suffit, sans appel à l'API)
    func restoreSession() {
        
        defer {
            
            isRestoring = false
            
        }
        
        isLoggedIn = (try? keychain.readToken()) != nil
        
    }
    
    // MARK: Restaurer la session au lancement en vérifiant le token auprès de l'API (lecture du profil), pendant l'écran de lancement
    func restoreSession(checkingWith profileService: any ProfileServicing) async {
        
        defer {
            
            isRestoring = false
            
        }
        
        // Sans token : connexion, aucun appel
        guard (try? keychain.readToken()) != nil else {
            
            isLoggedIn = false
            return
            
        }
        
        do {
            
            _ = try await profileService.fetchProfile()
            isLoggedIn = true
            
        } catch APIError.badStatus(401) {
            
            // Token refusé : APIClient l'a effacé ; retour à la connexion avec « session expirée »
            expireSession()
            
        } catch {
            
            // API injoignable : on garde la session, le premier appel tranchera
            isLoggedIn = true
            
        }
        
    }
    
    // MARK: Inscription + connexion directe (le service garde le jeton)
    func register(_ request: RegisterRequest) async throws {
        
        _ = try await service.register(request)
        
        errorMessage = nil
        isLoggedIn = true
        
    }
    
    // MARK: Connexion (le service garde le jeton)
    func login(email: String, password: String) async throws {
        
        _ = try await service.login(email: email, password: password)
        
        errorMessage = nil
        isLoggedIn = true
        
    }
    
    // MARK: Session refusée par l'API (401) : le token est déjà effacé par APIClient
    func expireSession() {
        
        isLoggedIn = false
        errorMessage = APIError.badStatus(401).message
        
    }
    
    // MARK: Déconnexion
    func logout() {
        
        try? keychain.deleteToken()
        // Aucune réponse de l'API (profil…) ne reste en cache sur l'iPhone
        URLCache.shared.removeAllCachedResponses()
        isLoggedIn = false
        errorMessage = nil
        
    }
    
}
