// Double du service du profil : renvoie le profil et la synthèse préparés (ou l'erreur) et garde les envois reçus.

import Foundation
@testable import ZakFit

final class StubProfileService: ProfileServicing {
    
    var profile: UserResponse
    var fetchError: (any Error)?
    var updateError: (any Error)?
    private(set) var updateCalls: [UpdateProfileRequest] = []
    private(set) var fetchCalls = 0
    var passwordError: (any Error)?
    private(set) var passwordCalls: [ChangePasswordRequest] = []
    var summary: SummaryResponse = PreviewProfileService.summary
    var summaryError: (any Error)?
    private(set) var summaryDays: [Date] = []
    // Appelé pendant la lecture de la synthèse (sélection d'un autre jour en plein chargement)
    var whileFetchingSummary: (@MainActor () async -> Void)?
    
    init(profile: UserResponse = PreviewProfileService.kayla) {
        
        self.profile = profile
        
    }
    
    func fetchProfile() async throws -> UserResponse {
        
        fetchCalls += 1
        
        if let fetchError { throw fetchError }
        
        return profile
        
    }
    
    // Comme l'API : les champs envoyés remplacent ceux du profil
    func updateProfile(_ request: UpdateProfileRequest) async throws -> UserResponse {
        
        updateCalls.append(request)
        
        if let updateError { throw updateError }
        
        profile.gender = request.gender
        profile.birthDate = request.birthDate
        profile.activityLevel = request.activityLevel
        profile.healthGoal = request.healthGoal
        profile.dietaryRestriction = request.dietaryRestriction
        profile.nutritionPlan = request.nutritionPlan
        
        return profile
        
    }
    
    func changePassword(_ request: ChangePasswordRequest) async throws {
        
        passwordCalls.append(request)
        
        if let passwordError { throw passwordError }
        
    }
    
    func fetchSummary(day: Date) async throws -> SummaryResponse {
        
        summaryDays.append(day)
        
        if let whileFetchingSummary {
            
            self.whileFetchingSummary = nil
            await whileFetchingSummary()
            
        }

        if let summaryError { throw summaryError }
        
        return summary
        
    }
    
    // Historique préparé pour chaque période demandée (premier jour → réponse) ; une période absente répond vide
    var histories: [Date: HistoryResponse] = [:]
    var historyError: (any Error)?
    private(set) var historyCalls: [(from: Date, to: Date)] = []
    // Appelé pendant la lecture de l'historique (autre période choisie en plein chargement)
    var whileFetchingHistory: (@MainActor () async -> Void)?
    
    func fetchHistory(from: Date, to: Date) async throws -> HistoryResponse {
        
        historyCalls.append((from, to))
        
        if let whileFetchingHistory {
            
            self.whileFetchingHistory = nil
            await whileFetchingHistory()
            
}

        if let historyError { throw historyError }
        
        return histories[from] ?? HistoryResponse(days: [])
        
    }
    
}
