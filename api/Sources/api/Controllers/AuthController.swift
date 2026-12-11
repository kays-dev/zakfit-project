// Compte : inscription (F04) et connexion (F05) ; chacune renvoie le jeton et le profil.

import Fluent
import JWT
import Vapor

struct AuthController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTES PUBLIQUES DU COMPTE (/main/auth)
        let auth = routes.grouped("auth")
        
        //POST /main/auth/register
        auth.post("register", use: register)
        
        //POST /main/auth/login
        auth.post("login", use: login)
        
    }
    
}

extension AuthController {
    
    //MARK: F04(s'inscrire) methods
    @Sendable
    func register(req: Request) async throws -> Response {
        
        try RegisterDTO.validate(content: req)
        let dto = try req.content.decode(RegisterDTO.self)
        
        try await checkIfEmailTaken(dto.normalizedEmail, on: req.db)
        
        // Hachage du mot de passe via BCrypt
        let user = dto.toModel(passwordHash: try Bcrypt.hash(dto.password))
        
        // Tout ou rien : le compte, la première pesée et le premier objectif
        do {
            
            try await req.db.transaction { db in
                
                try await user.save(on: db)
                try await createFirstWeighIn(for: user, from: dto, on: db)
                try await createFirstGoal(for: user, from: dto, on: db)
                
            }
            
        } catch let error as any DatabaseError where error.isConstraintFailure {
            
            // Deux inscriptions identiques au même moment : la contrainte UNIQUE de la base tranche
            throw UserError.takenEmail
            
        }
        
        let token = try JWTSigner.hs256(key: Secrets.jwt).sign(UserPayload(id: try user.requireID()))
        
        return try await AuthResponseDTO(token: token, user: try user.toDTO(weightKg: dto.weightKg)).encodeResponse(status: .created, for: req)
        
    }
    
}

extension AuthController {
    
    //MARK: F05(se connecter) methods
    @Sendable
    func login(req: Request) async throws -> AuthResponseDTO {
        
        let dto = try req.content.decode(LoginDTO.self)
        try dto.validate()
        
        // Rechercher l'utilisateur par e-mail (enregistré en minuscules)
        guard let user = try await User.query(on: req.db)
            .filter(\.$email == dto.normalizedEmail)
            .first() else {
            
            // Même temps de réponse qu'un mot de passe faux : on vérifie quand même un haché
            _ = try? Bcrypt.verify(dto.password, created: Self.timingHash)
            
            throw UserError.failedLogin
            
        }
        
        // Vérification du mot de passe : même erreur qu'un e-mail inconnu, pour ne pas révéler qu'un compte existe
        guard try Bcrypt.verify(dto.password, created: user.passwordHash) else {
            
            throw UserError.failedLogin
            
        }
        
        let token = try JWTSigner.hs256(key: Secrets.jwt).sign(UserPayload(id: try user.requireID()))
        
        return AuthResponseDTO(token: token, user: try user.toDTO(weightKg: try await user.latestWeightKg(on: req.db)))
        
    }
    
}

extension AuthController {
    
    //MARK: F05(se connecter) helpers
    
    // Haché bcrypt de référence, vérifié quand l'e-mail est inconnu (aucun compte ne l'utilise)
    private static let timingHash = (try? Bcrypt.hash(UUID().uuidString)) ?? ""
    
}

extension AuthController {
    
    //MARK: F04(s'inscrire) helpers
    
    //Refuser un e-mail déjà inscrit, quelle que soit sa casse (l'e-mail est enregistré en minuscules)
    private func checkIfEmailTaken(_ email: String, on db: any Database) async throws {
        
        let existingUser = try await User.query(on: db)
            .filter(\.$email == email)
            .first()
        
        if existingUser != nil {
            
            throw UserError.takenEmail
            
        }
        
    }
    
    //Créer la première pesée avec le poids saisi à l'inscription
    private func createFirstWeighIn(for user: User, from dto: RegisterDTO, on db: any Database) async throws {
        
        let weighIn = WeighIn()
        weighIn.$user.id = try user.requireID()
        weighIn.weightKg = dto.weightKg
        weighIn.weighedAt = Date()
        
        try await weighIn.save(on: db)
        
    }
    
    //Créer le premier objectif en mode automatique (ADR-0007, genre non précisé), avec le poids visé s'il est saisi
    private func createFirstGoal(for user: User, from dto: RegisterDTO, on db: any Database) async throws {
        
        let goal = Goal()
        goal.$user.id = try user.requireID()
        goal.startDate = Date()
        goal.calorieMode = .auto
        goal.dailyCalories = CalorieGoalCalculator.dailyCalories(
            weightKg: dto.weightKg,
            heightCm: dto.heightCm,
            age: CalorieGoalCalculator.age(birthDate: dto.birthDate),
            gender: .unspecified,
            activityLevel: dto.activityLevel,
            healthGoal: dto.healthGoal
        )
        goal.targetWeightKg = dto.targetWeightKg
        
        try await goal.save(on: db)
        
    }
    
}
