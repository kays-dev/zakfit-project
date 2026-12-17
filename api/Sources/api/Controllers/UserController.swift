// Profil de l'utilisateur connecté (F07), synthèse du tableau de bord (F19) et suppression du compte (F09) : toujours celui du jeton, jamais celui d'un autre.

import Fluent
import SQLKit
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
        
        //GET /main/me/summary
        me.get("summary", use: summary)
        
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
    
    //MARK: F19(consulter le tableau de bord) methods
    
    //Synthèse d'un jour : consommé, brûlé et restant, macros, minutes, semaine face aux objectifs et dernière séance ; totaux en SQL écrit à la main
    @Sendable
    func summary(req: Request) async throws -> SummaryResponseDTO {
        
        let userID = try req.auth.require(UserPayload.self).id
        
        guard let query = try? req.query.decode(SummaryQueryDTO.self) else {
            
            throw UserError.invalidQuery("Paramètres de la synthèse invalides")
            
        }
        
        let (day, start, end, weekStart, weekEnd) = try query.validate()
        
        guard let sql = req.db as? any SQLDatabase else { throw Abort(.internalServerError) }
        
        let consumed = try await consumedNutrients(userID: userID, day: day, on: sql)
        let activity = try await activityTotals(userID: userID, start: start, end: end, weekStart: weekStart, weekEnd: weekEnd, on: sql)
        
        // Objectif du jour : le dernier dont la date de début est antérieure ou égale
        let goal = try await Goal.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$startDate <= day)
            .sort(\.$startDate, .descending)
            .first()
        
        // Dernière séance de la semaine jusqu'à la fin du jour choisi
        let last = try await Activity.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$performedAt >= weekStart)
            .filter(\.$performedAt < end)
            .sort(\.$performedAt, .descending)
            .with(\.$activityType)
            .first()
        
        return SummaryResponseDTO(
            date: day,
            consumed: consumed,
            burnedKcal: activity.dayBurned,
            minutes: activity.dayMinutes,
            goal: goal?.toSummaryDTO(),
            remainingKcal: goal.map { ((Double($0.dailyCalories) - consumed.kcal + Double(activity.dayBurned)) * 10).rounded() / 10 },
            week: activity.week,
            lastActivity: try last.map { try $0.toDTO(type: $0.activityType) }
        )
        
    }
    
}

extension UserController {
    
    //MARK: F19(consulter le tableau de bord) helpers
    
    //Apports des repas du jour : valeur pour 100 g × quantité × grammes par unité / 100, additionnée sur toutes les lignes
    private func consumedNutrients(userID: UUID, day: Date, on sql: any SQLDatabase) async throws -> NutrientsDTO {
        
        // Toute la journée (B08) : un repas enregistré à 12:30 est du jour
        let (dayStart, dayEnd) = GoalDay.mealDayRange(day)
        
        let row = try await sql.raw("""
            SELECT
                CAST(COALESCE(SUM(f.kcal_100g * mi.quantity * fm.grams_per_unit / 100), 0) AS DOUBLE) AS kcal,
                CAST(COALESCE(SUM(f.protein_100g * mi.quantity * fm.grams_per_unit / 100), 0) AS DOUBLE) AS protein,
                CAST(COALESCE(SUM(f.carbs_100g * mi.quantity * fm.grams_per_unit / 100), 0) AS DOUBLE) AS carbs,
                CAST(COALESCE(SUM(f.fat_100g * mi.quantity * fm.grams_per_unit / 100), 0) AS DOUBLE) AS fat
            FROM meals m
            JOIN meal_items mi ON mi.meal_id = m.id
            JOIN food_measures fm ON fm.id = mi.food_measure_id
            JOIN foods f ON f.id = fm.food_id
            WHERE m.user_id = \(bind: userID) AND m.date >= \(bind: dayStart) AND m.date < \(bind: dayEnd)
            """).first()
        
        guard let row else { return .zero }
        
        return NutrientsDTO(
            kcal: try row.decode(column: "kcal", as: Double.self),
            protein: try row.decode(column: "protein", as: Double.self),
            carbs: try row.decode(column: "carbs", as: Double.self),
            fat: try row.decode(column: "fat", as: Double.self)
        ).rounded
        
    }
    
    //Séances du jour (kcal brûlées, minutes) et de sa semaine (séances, minutes, kcal), dans le fuseau de l'iPhone ; une séance sans calories compte 0 kcal
    private func activityTotals(userID: UUID, start: Date, end: Date, weekStart: Date, weekEnd: Date, on sql: any SQLDatabase) async throws -> (dayBurned: Int, dayMinutes: Int, week: SummaryWeekDTO) {
        
        let row = try await sql.raw("""
            SELECT
                CAST(COALESCE(SUM(CASE WHEN performed_at >= \(bind: start) AND performed_at < \(bind: end) THEN burned_calories END), 0) AS SIGNED) AS day_burned,
                CAST(COALESCE(SUM(CASE WHEN performed_at >= \(bind: start) AND performed_at < \(bind: end) THEN duration_min END), 0) AS SIGNED) AS day_minutes,
                CAST(COUNT(*) AS SIGNED) AS week_sessions,
                CAST(COALESCE(SUM(duration_min), 0) AS SIGNED) AS week_minutes,
                CAST(COALESCE(SUM(burned_calories), 0) AS SIGNED) AS week_burned
            FROM activities
            WHERE user_id = \(bind: userID) AND performed_at >= \(bind: weekStart) AND performed_at < \(bind: weekEnd)
            """).first()
        
        guard let row else { return (0, 0, SummaryWeekDTO(sessions: 0, minutes: 0, burnedKcal: 0)) }
        
        return (
            try row.decode(column: "day_burned", as: Int.self),
            try row.decode(column: "day_minutes", as: Int.self),
            SummaryWeekDTO(
                sessions: try row.decode(column: "week_sessions", as: Int.self),
                minutes: try row.decode(column: "week_minutes", as: Int.self),
                burnedKcal: try row.decode(column: "week_burned", as: Int.self)
            )
        )
        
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
