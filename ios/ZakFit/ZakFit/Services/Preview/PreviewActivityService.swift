// Double du service des activités pour les aperçus Xcode : quelques sports, la séance renvoyée telle quelle, une semaine de séances.

import Foundation

struct PreviewActivityService: ActivityServicing {
    
    static let types = ["running", "walking", "cycling", "swimming", "strength_training", "yoga"].map { ActivityTypeResponse(id: UUID(), name: $0) }
    
    func fetchTypes() async throws -> [ActivityTypeResponse] {
        
        Self.types
        
    }
    
    func addActivity(_ request: CreateActivityRequest) async throws -> ActivityResponse {
        
        ActivityResponse(id: UUID(), activityType: Self.types[0], performedAt: request.performedAt, durationMin: request.durationMin, burnedCalories: request.burnedCalories)
        
    }
    
    // Trois séances cette semaine (maquettes) : course, musculation, yoga
    func fetchActivities(day: Date, period: ActivityPeriod, typeID: UUID?, minDuration: Int?, sort: ActivitySort) async throws -> ActivityHistoryResponse {
        
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        
        let monday = calendar.dateInterval(of: .weekOfYear, for: day)?.start ?? day
        let at = { (offset: Int, hour: Int) in calendar.date(byAdding: .hour, value: offset * 24 + hour, to: monday) ?? monday }
        let all = [
            ActivityResponse(id: UUID(), activityType: Self.types[0], performedAt: at(3, 18), durationMin: 45, burnedCalories: 410),
            ActivityResponse(id: UUID(), activityType: Self.types[4], performedAt: at(1, 12), durationMin: 60, burnedCalories: 320),
            ActivityResponse(id: UUID(), activityType: Self.types[5], performedAt: at(0, 7), durationMin: 30, burnedCalories: nil)
        ]
        // Filtres et tri appliqués à peu près comme l'API (F35) : l'aperçu réagit aux puces et au menu de tri
        let activities = all
            .filter { activity in (typeID.map { activity.activityType.id == $0 } ?? true) && (minDuration.map { activity.durationMin >= $0 } ?? true) }
            .sorted { lhs, rhs in
                
                switch sort {
                    
                case .dateDesc : lhs.performedAt > rhs.performedAt
                case .dateAsc : lhs.performedAt < rhs.performedAt
                case .type : lhs.activityType.title < rhs.activityType.title
                case .duration : lhs.durationMin > rhs.durationMin
                    
                }
                
            }
        let days = (0..<7).map { offset in
            
            let date = calendar.date(byAdding: .day, value: offset, to: monday) ?? monday
            let components = calendar.dateComponents([.year, .month, .day], from: date)
            
            return ActivityDayMinutes(date: String(format: "%04d-%02d-%02d", components.year ?? 0, components.month ?? 0, components.day ?? 0), minutes: [30, 60, 0, 45, 0, 0, 0][offset])
            
        }
        
        return ActivityHistoryResponse(
            activities: activities,
            summary: ActivityTotal(sessions: activities.count, minutes: activities.map(\.durationMin).reduce(0, +)),
            week: ActivityWeek(start: days[0].date, days: days, total: ActivityTotal(sessions: 3, minutes: 135), goal: WeekGoal(sessions: 4, activeMinutes: 180)),
            usedTypes: [Self.types[0], Self.types[4], Self.types[5], Self.types[2]]
        )
        
    }
    
}
