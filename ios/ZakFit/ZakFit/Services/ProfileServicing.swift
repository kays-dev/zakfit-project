// Ce que l'app attend du service du profil : le vrai service dans l'app, un double dans les tests.

import Foundation

protocol ProfileServicing {
    
    func fetchProfile() async throws -> UserResponse
    func updateProfile(_ request: UpdateProfileRequest) async throws -> UserResponse
    func changePassword(_ request: ChangePasswordRequest) async throws
    func fetchSummary(day: Date) async throws -> SummaryResponse
    func fetchHistory(from: Date, to: Date) async throws -> HistoryResponse
    
}
