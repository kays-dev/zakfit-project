// Ce que l'app attend du service des activités : le vrai service dans l'app, un double dans les tests.

import Foundation

protocol ActivityServicing {
    
    func fetchTypes() async throws -> [ActivityTypeResponse]
    func addActivity(_ request: CreateActivityRequest) async throws -> ActivityResponse
    func fetchActivities(day: Date, period: ActivityPeriod, typeID: UUID?, minDuration: Int?, sort: ActivitySort) async throws -> ActivityHistoryResponse
    
}
