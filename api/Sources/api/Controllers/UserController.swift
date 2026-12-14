// Profil de l'utilisateur connecté (F07) et suppression du compte (F09) : toujours celui du jeton, jamais celui d'un autre.

import Fluent
import Vapor

struct UserController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTES PROTÉGÉES DU PROFIL (/main/me)
        let me = routes.grouped("me")
        
        //DELETE /main/me
        me.delete(use: delete)
        
        //GET /main/me
        me.get(use: show)
        
        //PATCH /main/me
        me.patch(use: update)
        
        //PUT /main/me/password
        me.put("password", use: changePassword)
        
    }
    
}

extension UserController {
    
    //MARK: F07(gérer son profil) methods
    
    //Lire le profil, avec le poids de la dernière pesée
    @Sendable
    func show(req: Request) async throws -> UserResponseDTO {
        
        let user = try await fetchUser(req)
        
        return try user.toDTO(weightKg: try await user.latestWeightKg(on: req.db))
        
    }
    
    //Modifier les champs envoyés ; un poids crée une pesée ; un objectif automatique est recalculé
    @Sendable
    func update(req: Request) async throws -> UserResponseDTO {
        
        try UpdateUserDTO.validate(content: req)
        let dto = try req.content.decode(UpdateUserDTO.self)
        
        let user = try await fetchUser(req)
        let day = try GoalDay.day(from: req.query[String.self, at: "date"])
        
        if let email = dto.normalizedEmail, email != user.email {
            
            try await checkIfEmailTaken(email, on: req.db)
            
        }
        
        dto.apply(to: user)
        
        // Tout ou rien : le profil et la nouvelle pesée
        do {
            
            try await req.db.transaction { db in
                
                try await user.save(on: db)
                
                if let weightKg = dto.weightKg {
                    
                    try await createWeighIn(weightKg, for: user, on: db)
                    
                }
                
                // Objectif automatique : recalculé pour le jour de l'iPhone (paramètre date, ADR-0010)
                try await user.refreshAutoGoal(day: day, on: db)
                
            }
            
        } catch let error as any DatabaseError where error.isConstraintFailure {
            
            // Deux comptes qui prennent le même e-mail au même moment : la contrainte UNIQUE tranche
            // (seule contrainte que cette écriture peut violer : les valeurs sont validées, la pesée vise l'utilisateur du jeton
            // et l'objectif recalculé remplace celui du jour au lieu d'en créer un second)
            throw UserError.takenEmail
            
        }
        
        return try user.toDTO(weightKg: try await user.latestWeightKg(on: req.db))
        
    }
    
}

extension UserController {
    
    //MARK: F08(changer son mot de passe) methods
    
    //Changer le mot de passe : l'actuel est vérifié, le nouveau est haché ; la session reste ouverte
    @Sendable
    func changePassword(req: Request) async throws -> HTTPStatus {
        
        try ChangePasswordDTO.validate(content: req)
        let dto = try req.content.decode(ChangePasswordDTO.self)
        
        let user = try await fetchUser(req)
        
        guard try Bcrypt.verify(dto.currentPassword, created: user.passwordHash) else {
            
            throw UserError.wrongCurrentPassword
            
        }
        
        // Hachage du nouveau mot de passe via BCrypt
        user.passwordHash = try Bcrypt.hash(dto.newPassword)
        try await user.save(on: req.db)
        
        return .noContent
        
    }
    
}

extension UserController {
    
    //MARK: F07(gérer son profil) helpers
    
    //Récupérer l'utilisateur du jeton (supprimé entre-temps : la session n'est plus valable)
    private func fetchUser(_ req: Request) async throws -> User {
        
        let payload = try req.auth.require(UserPayload.self)
        
        guard let user = try await User.find(payload.id, on: req.db) else {
            
            throw AccessError.failedAuth
            
        }
        
        return user
        
    }
    
    //Refuser un e-mail déjà utilisé par un autre compte (l'e-mail est enregistré en minuscules)
    private func checkIfEmailTaken(_ email: String, on db: any Database) async throws {
        
        let existingUser = try await User.query(on: db)
            .filter(\.$email == email)
            .first()
        
        if existingUser != nil {
            
            throw UserError.takenEmail
            
        }
        
    }
    
    //Créer une pesée datée de maintenant avec le poids saisi
    private func createWeighIn(_ weightKg: Double, for user: User, on db: any Database) async throws {
        
        let weighIn = WeighIn()
        weighIn.$user.id = try user.requireID()
        weighIn.weightKg = weightKg
        weighIn.weighedAt = Date()
        
        try await weighIn.save(on: db)
        
    }
    
}

extension UserController {
    
    //MARK: F09(supprimer son compte) methods
    
    //Supprimer le compte et toutes ses données, en transaction : les repas d'abord, puis le compte (le reste suit en cascade)
    @Sendable
    func delete(req: Request) async throws -> HTTPStatus {
        
        let user = try await fetchUser(req)
        let userID = try user.requireID()
        
        try await req.db.transaction { db in
            
            // Les lignes de repas peuvent viser les aliments personnalisés du compte : les repas partent en premier
            try await Meal.query(on: db)
                .filter(\.$user.$id == userID)
                .delete()
            
            try await user.delete(on: db)
            
        }
        
        return .noContent
        
    }
    
}
