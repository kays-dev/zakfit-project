// Double du service du profil pour les aperçus Xcode : le profil de Kayla des maquettes.

import Foundation

struct PreviewProfileService: ProfileServicing {
    
    static let kayla = UserResponse(
        id: UUID(),
        firstName: "Kayla",
        lastName: "Stanford",
        email: "kayla.stanford@zakfit.app",
        birthDate: ISO8601DateFormatter().date(from: "1995-04-12T12:00:00Z"),
        gender: .female,
        heightCm: 168,
        weightKg: 72,
        activityLevel: .moderate,
        healthGoal: .lose,
        dietaryRestriction: .noRestriction,
        nutritionPlan: .highProtein
    )
    
    func fetchProfile() async throws -> UserResponse {
        
        Self.kayla
        
    }
    
    func updateProfile(_ request: UpdateProfileRequest) async throws -> UserResponse {
        
        var profile = Self.kayla
        profile.gender = request.gender
        profile.birthDate = request.birthDate
        profile.activityLevel = request.activityLevel
        profile.healthGoal = request.healthGoal
        profile.dietaryRestriction = request.dietaryRestriction
        profile.nutritionPlan = request.nutritionPlan
        
        return profile
        
    }
    
    func changePassword(_ request: ChangePasswordRequest) async throws { }
    
}
