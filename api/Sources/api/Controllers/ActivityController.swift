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
