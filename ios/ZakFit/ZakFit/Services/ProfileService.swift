// Service du profil : lecture et modification du profil de l'utilisateur connecté, synthèse de sa journée (routes protégées).

import Foundation

struct ProfileService: ProfileServicing {
    
    let apiClient: APIClient
    
    // MARK: Lire le profil (avec le poids de la dernière pesée)
    func fetchProfile() async throws -> UserResponse {
        
        try await apiClient.request(path: "main/me")
        
    }
    
    // MARK: Enregistrer les champs modifiés du profil ; le jour de l'iPhone sert au recalcul de l'objectif automatique (ADR-0010)
    func updateProfile(_ request: UpdateProfileRequest) async throws -> UserResponse {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        
        return try await apiClient.request(path: "main/me", method: .patch, query: ["date": formatter.string(from: Date())], body: request)
        
    }
    
    // MARK: Changer le mot de passe (réponse 204, sans contenu)
    func changePassword(_ request: ChangePasswordRequest) async throws {
        
        _ = try await apiClient.perform(path: "main/me/password", method: .put, body: request)
        
    }
    
    // MARK: Lire la synthèse d'un jour (tableau de bord) : jour et fuseau de l'iPhone (ADR-0010)
    func fetchSummary(day: Date) async throws -> SummaryResponse {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        
        return try await apiClient.request(path: "main/me/summary", query: ["date": formatter.string(from: day), "tz": TimeZone.current.identifier])
        
    }

    // MARK: Lire les totaux de chaque jour d'une période (historique) : premier et dernier jour, fuseau de l'iPhone (ADR-0010)
    func fetchHistory(from: Date, to: Date) async throws -> HistoryResponse {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        
        return try await apiClient.request(path: "main/me/history", query: ["from": formatter.string(from: from), "to": formatter.string(from: to), "tz": TimeZone.current.identifier])
        
    }
    
}
