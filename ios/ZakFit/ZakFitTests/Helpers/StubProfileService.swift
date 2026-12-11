// Double du service du profil : renvoie le profil préparé (ou l'erreur) et garde les envois reçus.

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
    
}
