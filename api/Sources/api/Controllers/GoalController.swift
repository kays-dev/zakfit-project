// Objectifs : estimation publique de l'objectif calorique (F04), objectifs de l'utilisateur connecté (F10), objectif calculé depuis son profil (F11).

import Fluent
import Vapor

struct GoalController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTES PUBLIQUES DES OBJECTIFS (/main/goals)
        let goals = routes.grouped("goals")
        
        //POST /main/goals/estimate
        goals.post("estimate", use: estimate)
        
        // ROUTES PROTÉGÉES DES OBJECTIFS (/main/goals) : jeton JWT exigé
        let protectedGoals = goals.grouped(JWTMiddleware())
        
        //GET /main/goals/current
        protectedGoals.get("current", use: current)
        
        //GET /main/goals/estimate
        protectedGoals.get("estimate", use: profileEstimate)
        
        //POST /main/goals
        protectedGoals.post(use: create)
        
    }
    
}

extension GoalController {
    
    //MARK: F04(s'inscrire) methods
    
    //Calculer l'objectif calorique de départ sans rien enregistrer (même calcul que l'inscription)
    @Sendable
    func estimate(req: Request) async throws -> GoalEstimateResponseDTO {
        
        try EstimateGoalDTO.validate(content: req)
        let dto = try req.content.decode(EstimateGoalDTO.self)
        
        let calories = CalorieGoalCalculator.dailyCalories(
            weightKg: dto.weightKg,
            heightCm: dto.heightCm,
            age: CalorieGoalCalculator.age(birthDate: dto.birthDate),
            gender: .unspecified,
            activityLevel: dto.activityLevel,
            healthGoal: dto.healthGoal
        )
        
        return GoalEstimateResponseDTO(dailyCalories: calories)
        
    }
    
}

extension GoalController {
    
    //MARK: F10(définir ses objectifs) methods
    
    //Lire l'objectif d'un jour (aujourd'hui par défaut) : le dernier dont la date de début est antérieure ou égale
    @Sendable
    func current(req: Request) async throws -> GoalResponseDTO {
        
        let userID = try req.auth.require(UserPayload.self).id
        let day = try GoalDay.day(from: req.query[String.self, at: "date"])
        
        guard let goal = try await Goal.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$startDate <= day)
            .sort(\.$startDate, .descending)
            .first() else {
            
            throw GoalError.notFound
            
        }
        
        return try goal.toDTO()
        
    }
    
    //Enregistrer l'objectif du jour : il remplace celui du même jour, les jours passés ne changent pas
    @Sendable
    func create(req: Request) async throws -> Response {
        
        try CreateGoalDTO.validate(content: req)
        let dto = try req.content.decode(CreateGoalDTO.self)
        let userID = try req.auth.require(UserPayload.self).id
        
        guard let user = try await User.find(userID, on: req.db) else {
            
            throw AccessError.failedAuth
            
        }
        
        if let targetDate = dto.targetDate, GoalDay.startOfDay(targetDate) <= dto.startDay {
            
            throw GoalError.targetDateBeforeStart
            
        }
        
        let dailyCalories = try await calories(for: dto, user: user, on: req.db)
        
        // Un objectif par jour de début : celui du jour est remplacé
        let goal = try await Goal.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$startDate == dto.startDay)
            .first() ?? Goal()
        
        goal.$user.id = userID
        goal.startDate = dto.startDay
        goal.calorieMode = dto.calorieMode
        goal.dailyCalories = dailyCalories
        goal.proteinG = dto.proteinG
        goal.carbsG = dto.carbsG
        goal.fatG = dto.fatG
        goal.weeklySessions = dto.weeklySessions
        goal.weeklyBurnedCalories = dto.weeklyBurnedCalories
        goal.weeklyActiveMinutes = dto.weeklyActiveMinutes
        // Poids visé effacé ou non envoyé : pas de poids visé (décision du 11/12)
        goal.targetWeightKg = dto.targetWeightKg
        goal.targetDate = dto.targetDate.map(GoalDay.startOfDay)
        
        try await goal.save(on: req.db)
        
        return try await goal.toDTO().encodeResponse(status: .created, for: req)
        
    }
    
}

extension GoalController {
    
    //MARK: F10(définir ses objectifs) helpers
    
    //Calories du jour : saisies en mode manuel, calculées depuis le profil et le dernier poids en mode automatique (ADR-0007)
    private func calories(for dto: CreateGoalDTO, user: User, on db: any Database) async throws -> Int {
        
        switch dto.calorieMode {
            
        case .manual :
            
            guard let dailyCalories = dto.dailyCalories else {
                
                throw GoalError.missingCalories
                
            }
            
            return dailyCalories
            
        case .auto :
            
            return try await user.calorieEstimate(on: db).dailyCalories
            
        }
        
    }
    
}

extension GoalController {
    
    //MARK: F11(calculer l'objectif calorique) methods
    
    //Calculer l'objectif depuis le profil du jeton et la dernière pesée, sans rien enregistrer ; profil incomplet : 400 avec missingFields
    @Sendable
    func profileEstimate(req: Request) async throws -> GoalEstimateResponseDTO {
        
        let userID = try req.auth.require(UserPayload.self).id
        
        guard let user = try await User.find(userID, on: req.db) else {
            
            throw AccessError.failedAuth
            
        }
        
        return try await user.calorieEstimate(on: req.db)
        
    }
    
}
