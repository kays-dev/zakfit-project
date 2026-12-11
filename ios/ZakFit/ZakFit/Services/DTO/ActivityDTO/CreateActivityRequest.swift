// Corps de POST /main/activities : type, date, durée, calories facultatives.

import Foundation

struct CreateActivityRequest: Encodable, Equatable {
    
    let activityTypeId: UUID
    let performedAt: Date
    let durationMin: Int
    let burnedCalories: Int?
    
}
