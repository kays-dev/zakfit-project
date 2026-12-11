// Double du service des activités : renvoie les types préparés (ou l'erreur) et garde les séances reçues.

import Foundation
@testable import ZakFit

final class StubActivityService: ActivityServicing {
    
    var types: [ActivityTypeResponse] = PreviewActivityService.types
    var fetchError: (any Error)?
    var addError: (any Error)?
    private(set) var addCalls: [CreateActivityRequest] = []
    
    func fetchTypes() async throws -> [ActivityTypeResponse] {
        
        if let fetchError { throw fetchError }
        
        return types
        
    }
    
    func addActivity(_ request: CreateActivityRequest) async throws -> ActivityResponse {
        
        addCalls.append(request)
        
        if let addError { throw addError }
        
        let type = types.first { $0.id == request.activityTypeId } ?? types[0]
        
        return ActivityResponse(id: UUID(), activityType: type, performedAt: request.performedAt, durationMin: request.durationMin, burnedCalories: request.burnedCalories)
        
    }
    
}
