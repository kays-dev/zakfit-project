// Service du profil : lecture et modification du profil de l'utilisateur connecté (route protégée).

import Foundation

struct ProfileService: ProfileServicing {
    
    let apiClient: APIClient
    
    // MARK: Lire le profil (avec le poids de la dernière pesée)
    func fetchProfile() async throws -> UserResponse {
        
        try await apiClient.request(path: "main/me")
        
    }
    
    // MARK: Enregistrer les champs modifiés du profil
    func updateProfile(_ request: UpdateProfileRequest) async throws -> UserResponse {
        
        try await apiClient.request(path: "main/me", method: .patch, body: request)
        
    }
    
    // MARK: Changer le mot de passe (réponse 204, sans contenu)
    func changePassword(_ request: ChangePasswordRequest) async throws {
        
        _ = try await apiClient.perform(path: "main/me/password", method: .put, body: request)
        
    }
    
}
