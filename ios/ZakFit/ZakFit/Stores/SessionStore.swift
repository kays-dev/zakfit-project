// Session de l'app : un token accepté par l'API (ou une API injoignable) ouvre la barre d'onglets, sinon l'écran de connexion.

import Foundation
import Observation

@MainActor
@Observable
final class SessionStore {
    
    private(set) var isRestoring = true
    private(set) var isLoggedIn = false
    
    // Raison de la fermeture, affichée sur l'écran de connexion
    enum EndReason {
        
        case expired
        case unreadable
        
    }
    
    private(set) var endReason: EndReason?
    
    // Message à afficher sur l'écran de connexion (session expirée ou illisible)
    var errorMessage: String? {
        
        switch endReason {
            
        case .expired : APIError.badStatus(401).message
        case .unreadable : APIError.sessionUnreadable.message
        case nil : nil
            
        }
        
    }
    
    private let keychain: any TokenStoring
    private let service: any AuthServicing
    
    init(keychain: any TokenStoring, service: any AuthServicing) {
        
        self.keychain = keychain
        self.service = service
        
    }
    
    // MARK: Restaurer la session au lancement (token vérifié par l'API)
    // Lecture du profil pendant l'écran de lancement : le profil reçu reste dans le store, sans second appel
    func restoreSession(checkingWith profileStore: ProfileStore) async {
        
        defer {
            
            isRestoring = false
            
        }
        
        // Sans token : connexion, aucun appel
        guard (try? keychain.readToken()) != nil else {
            
            isLoggedIn = false
            return
            
        }
        
        do {
            
            try await profileStore.load()
            isLoggedIn = true
            
        } catch APIError.badStatus(401) {
            
            // Token refusé : APIClient a déjà fermé la session avec sa raison ; ce catch empêche le catch suivant de la garder
            if endReason == nil { expireSession() }
            
        } catch {
            
            // API injoignable ou en erreur : on garde la session, le premier appel tranchera
            isLoggedIn = true
            
        }
        
    }
    
    // MARK: Inscription + connexion directe (le service garde le jeton)
    func register(_ request: RegisterRequest) async throws {
        
        _ = try await service.register(request)
        
        endReason = nil
        isLoggedIn = true
        
    }
    
    // MARK: Connexion (le service garde le jeton)
    func login(email: String, password: String) async throws {
        
        _ = try await service.login(email: email, password: password)
        
        endReason = nil
        isLoggedIn = true
        
    }
    
    // MARK: Session refusée par l'API (401) : le token est déjà effacé par APIClient
    func expireSession() {
        
        isLoggedIn = false
        endReason = .expired
        
    }
    
    // MARK: Session illisible (Keychain en erreur pendant un 401) : retour à la connexion
    func closeUnreadableSession() {
        
        isLoggedIn = false
        endReason = .unreadable
        
    }
    
    // MARK: Suppression du compte : l'API efface tout, puis la session se ferme comme à la déconnexion
    func deleteAccount() async throws {
        
        try await service.deleteAccount()
        logout()
        
    }
    
    // MARK: Déconnexion
    func logout() {
        
        try? keychain.deleteToken()
        // Aucune réponse de l'API (profil…) ne reste en cache sur l'iPhone
        URLCache.shared.removeAllCachedResponses()
        isLoggedIn = false
        endReason = nil
        
    }
    
}
