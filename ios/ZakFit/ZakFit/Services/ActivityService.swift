// Service des activités : types de sport, enregistrement d'une séance et historique (routes protégées).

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
    
    // MARK: Lire les séances d'une période (jour, semaine ou mois du jour de référence), dans le fuseau de l'iPhone
    func fetchActivities(day: Date, period: ActivityPeriod, typeID: UUID?, minDuration: Int?, sort: ActivitySort) async throws -> ActivityHistoryResponse {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        
        return try await apiClient.request(path: "main/activities", query: [
            "date": formatter.string(from: day),
            "period": period.rawValue,
            "tz": TimeZone.current.identifier,
            "type": typeID?.uuidString,
            "minDuration": minDuration.map(String.init),
            "sort": sort.rawValue
        ])
        
    }
    
}
