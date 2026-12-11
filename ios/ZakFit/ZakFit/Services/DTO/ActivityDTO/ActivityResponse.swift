// Séance renvoyée par l'API.

import Foundation

struct ActivityResponse: Decodable, Equatable {
    
    let id: UUID
    let activityType: ActivityTypeResponse
    let performedAt: Date
    let durationMin: Int
    let burnedCalories: Int?
    
}
