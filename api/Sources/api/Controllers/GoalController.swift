// Objectifs : estimation de l'objectif calorique avant l'inscription (F04) ; la gestion des objectifs arrive avec F10 et F11.

import Vapor

struct GoalController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTES PUBLIQUES DES OBJECTIFS (/main/goals)
        let goals = routes.grouped("goals")
        
        //POST /main/goals/estimate
        goals.post("estimate", use: estimate)
        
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
