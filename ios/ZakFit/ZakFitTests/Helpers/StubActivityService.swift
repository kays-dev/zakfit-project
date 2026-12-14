// Double du service des activités : renvoie les types préparés (ou l'erreur), garde les séances reçues ; renvoie l'historique préparé.

import Foundation
@testable import ZakFit

final class StubActivityService: ActivityServicing {
    
    var types: [ActivityTypeResponse] = PreviewActivityService.types
    var fetchError: (any Error)?
    var addError: (any Error)?
    private(set) var addCalls: [CreateActivityRequest] = []
    // Historique renvoyé par fetchActivities (ou selon la demande), demandes reçues, attente avant chaque réponse par numéro d'appel
    var history = ActivityHistoryResponse(activities: [], summary: .zero, week: ActivityWeek(start: "2026-12-14", days: [], total: .zero, goal: nil), usedTypes: [])
    var historyError: (any Error)?
    var historyFor: ((HistoryCall) -> ActivityHistoryResponse)?
    var delays: [Duration] = []
    private(set) var historyCalls: [HistoryCall] = []
    
    struct HistoryCall: Equatable {
        
        let day: Date
        let period: ActivityPeriod
        let typeID: UUID?
        let minDuration: Int?
        let sort: ActivitySort
        
    }
    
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
    
    func fetchActivities(day: Date, period: ActivityPeriod, typeID: UUID?, minDuration: Int?, sort: ActivitySort) async throws -> ActivityHistoryResponse {
        
        let call = HistoryCall(day: day, period: period, typeID: typeID, minDuration: minDuration, sort: sort)
        let number = historyCalls.count
        historyCalls.append(call)
        
        if number < delays.count { try? await Task.sleep(for: delays[number]) }
        
        if let historyError { throw historyError }
        
        return historyFor?(call) ?? history
        
    }
    
}
