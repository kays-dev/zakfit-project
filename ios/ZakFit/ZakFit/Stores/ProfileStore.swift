// Profil de l'utilisateur connecté, partagé par toute l'app : chargé une fois (GET /main/me), modifié par lui seul (PATCH /main/me), vidé à la fermeture de la session (ADR-0023).

import Foundation
import Observation

@MainActor
@Observable
final class ProfileStore {
    
    // MARK: - Données
    // nil tant que la session n'est pas ouverte ou que /me n'a pas répondu
    private(set) var profile: UserResponse?
    
    private let service: any ProfileServicing
    // Augmente à chaque fermeture de session : une réponse d'avant la fermeture est ignorée (jamais le profil du compte précédent)
    private var generation = 0
    
    init(service: any ProfileServicing) {
        
        self.service = service
        
    }
    
    // MARK: - Intentions
    
    //Charger (ou recharger) le profil depuis l'API et le garder
    @discardableResult
    func load() async throws -> UserResponse {
        
        let started = generation
        let profile = try await service.fetchProfile()
        
        if started == generation { self.profile = profile }
        
        return profile
        
    }
    
    //Charger le profil seulement s'il n'est pas encore là (après une connexion) ; une erreur laisse le profil vide
    func loadIfNeeded() async {
        
        guard profile == nil else { return }
        
        _ = try? await load()
        
    }
    
    //Enregistrer les champs modifiés : le profil renvoyé par l'API remplace celui du store pour tous les écrans
    @discardableResult
    func update(_ request: UpdateProfileRequest) async throws -> UserResponse {
        
        let started = generation
        let profile = try await service.updateProfile(request)
        
        if started == generation { self.profile = profile }
        
        return profile
        
    }
    
    //Session fermée (déconnexion, expiration, suppression du compte) : rien ne reste du compte précédent
    func clear() {
        
        generation += 1
        profile = nil
        
    }
    
}
