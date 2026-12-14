// Activités : liste des types de sport et enregistrement d'une séance (F17) ; toujours pour l'utilisateur du jeton.

import Fluent
import Vapor

struct ActivityController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTES PROTÉGÉES DES ACTIVITÉS (/main/activity-types, /main/activities)
        //GET /main/activity-types
        routes.get("activity-types", use: types)
        
        let activities = routes.grouped("activities")
        
        //POST /main/activities
        activities.post(use: create)

        //GET /main/activities?date=&period=&tz=&type=&minDuration=&sort=
        activities.get(use: history)

    }

}

extension ActivityController {
    
    //MARK: F17(ajouter une activité) methods
    
    //Lister les types de sport (liste fixe), par nom
    @Sendable
    func types(req: Request) async throws -> [ActivityTypeResponseDTO] {
        
        try await ActivityType.query(on: req.db)
            .sort(\.$name)
            .all()
            .map { try $0.toDTO() }
        
    }
    
    //Enregistrer une séance au nom de l'utilisateur du jeton
    @Sendable
    func create(req: Request) async throws -> Response {
        
        let userID = try req.auth.require(UserPayload.self).id
        
        // Corps illisible ou incomplet : même message générique que les valeurs hors bornes
        guard let dto = try? req.content.decode(CreateActivityDTO.self) else {
            
            throw ActivityError.invalidData
            
        }
        
        try dto.validate()
        
        guard let type = try await ActivityType.find(dto.activityTypeId, on: req.db) else {
            
            throw ActivityError.invalidData
            
        }
        
        let activity = Activity()
        activity.$user.id = userID
        activity.$activityType.id = try type.requireID()
        activity.performedAt = dto.performedAt
        activity.durationMin = dto.durationMin
        activity.burnedCalories = dto.burnedCalories
        
        try await activity.save(on: req.db)
        
        return try await activity.toDTO(type: type).encodeResponse(status: .created, for: req)
        
    }
    
}

extension ActivityController {
    
    //MARK: F18(consulter l'historique des activités) methods
    
    //Séances d'une période (jour, semaine ou mois du jour de référence) filtrées et triées, semaine du jour de référence et types déjà enregistrés
    @Sendable
    func history(req: Request) async throws -> ActivityHistoryResponseDTO {
        
        let userID = try req.auth.require(UserPayload.self).id
        
        guard let query = try? req.query.decode(ActivityHistoryQueryDTO.self) else {
            
            throw ActivityError.invalidQuery("Paramètres de l'historique invalides")
            
        }
        
        let (day, start, end, weekStart, weekEnd, phoneCalendar, typeID, minDuration, sort) = try query.validate()
        
        if let typeID, try await ActivityType.find(typeID, on: req.db) == nil {
            
            throw ActivityError.invalidQuery("Type d'activité à choisir dans la liste")
            
        }
        
        // Séances de la période et de sa semaine en une requête, avec leur type
        let activities = try await Activity.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$performedAt >= min(start, weekStart))
            .filter(\.$performedAt < max(end, weekEnd))
            .with(\.$activityType)
            .all()
        
        let listed = sorted(activities.filter { activity in
            
            activity.performedAt >= start && activity.performedAt < end
                && (typeID.map { activity.$activityType.id == $0 } ?? true)
                && (minDuration.map { activity.durationMin >= $0 } ?? true)
            
        }, by: sort)
        
        let week = activities.filter { $0.performedAt >= weekStart && $0.performedAt < weekEnd }
        
        // Objectif du jour de référence : le dernier dont la date de début est antérieure ou égale
        let goal = try await Goal.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$startDate <= day)
            .sort(\.$startDate, .descending)
            .first()
        
        return ActivityHistoryResponseDTO(
            activities: try listed.map { try $0.toDTO(type: $0.activityType) },
            summary: total(of: listed),
            week: ActivityWeekDTO(
                start: GoalDay.text(from: weekStart, in: phoneCalendar),
                days: weekDays(week, from: weekStart, in: phoneCalendar),
                total: total(of: week),
                goal: goal?.toWeekDTO()
            ),
            usedTypes: try await usedTypes(userID: userID, on: req.db)
        )
        
    }
    
}

extension ActivityController {
    
    //MARK: F18(consulter l'historique des activités) helpers
    
    //Trier les séances ; à égalité, les plus récentes d'abord
    private func sorted(_ activities: [Activity], by sort: ActivityHistoryQueryDTO.Sort) -> [Activity] {
        
        activities.sorted { first, second in
            
            switch sort {
                
            case .dateDesc : first.performedAt > second.performedAt
            case .dateAsc : first.performedAt < second.performedAt
            // Par famille : l'ordre des identifiants des types (course, vélo, natation, musculation, yoga…)
            case .type : first.$activityType.id == second.$activityType.id ? first.performedAt > second.performedAt : first.$activityType.id.uuidString < second.$activityType.id.uuidString
            case .duration : first.durationMin == second.durationMin ? first.performedAt > second.performedAt : first.durationMin > second.durationMin
                
            }
            
        }
        
    }
    
    //Nombre de séances et minutes
    private func total(of activities: [Activity]) -> ActivityTotalDTO {
        
        ActivityTotalDTO(sessions: activities.count, minutes: activities.map(\.durationMin).reduce(0, +))
        
    }
    
    //Minutes de chaque jour de la semaine, du lundi au dimanche, comptées dans le fuseau de l'iPhone
    private func weekDays(_ activities: [Activity], from weekStart: Date, in calendar: Calendar) -> [ActivityDayMinutesDTO] {
        
        let minutes = Dictionary(grouping: activities) { GoalDay.text(from: $0.performedAt, in: calendar) }
            .mapValues { $0.map(\.durationMin).reduce(0, +) }
        
        return (0..<7).compactMap { offset in
            
            calendar.date(byAdding: .day, value: offset, to: weekStart).map { date in
                
                let text = GoalDay.text(from: date, in: calendar)
                
                return ActivityDayMinutesDTO(date: text, minutes: minutes[text] ?? 0)
                
            }
            
        }
        
    }
    
    //Types des séances déjà enregistrées par l'utilisateur, sans doublon, rangés par famille (ordre des identifiants)
    private func usedTypes(userID: UUID, on db: any Database) async throws -> [ActivityTypeResponseDTO] {
        
        let typeIDs = try await Activity.query(on: db)
            .filter(\.$user.$id == userID)
            .all(\.$activityType.$id)
        
        guard !typeIDs.isEmpty else { return [] }
        
        return try await ActivityType.query(on: db)
            .filter(\.$id ~~ Set(typeIDs))
            .sort(\.$id)
            .all()
            .map { try $0.toDTO() }
        
    }
    
}
