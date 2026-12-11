// Service des activités : types de sport et enregistrement d'une séance (routes protégées).

import Foundation

struct ActivityService: ActivityServicing {
    
    let apiClient: APIClient
    
    // MARK: Lister les types de sport
    func fetchTypes() async throws -> [ActivityTypeResponse] {
        
        try await apiClient.request(path: "main/activity-types")
        
    }
    
    // MARK: Enregistrer une séance
    func addActivity(_ request: CreateActivityRequest) async throws -> ActivityResponse {
        
        try await apiClient.request(path: "main/activities", method: .post, body: request)
        
    }
    
}
