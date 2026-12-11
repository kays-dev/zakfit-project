// Double du service des activités pour les aperçus Xcode : quelques sports, la séance renvoyée telle quelle.

import Foundation

struct PreviewActivityService: ActivityServicing {
    
    static let types = ["running", "walking", "cycling", "swimming", "strength_training", "yoga"].map { ActivityTypeResponse(id: UUID(), name: $0) }
    
    func fetchTypes() async throws -> [ActivityTypeResponse] {
        
        Self.types
        
    }
    
    func addActivity(_ request: CreateActivityRequest) async throws -> ActivityResponse {
        
        ActivityResponse(id: UUID(), activityType: Self.types[0], performedAt: request.performedAt, durationMin: request.durationMin, burnedCalories: request.burnedCalories)
        
    }
    
}
