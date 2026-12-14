// Logique propre au compte : date de naissance rangée au jour (B07), objectif calorique calculé depuis le profil, recalcul de l'objectif automatique (F11).

import Fluent
import Foundation

extension User {
    
    //MARK: B07(dates de naissance avant 1970) helpers
    
    //Ranger la date de naissance au jour, à minuit UTC : avant 1970, le pilote MySQL écrit mal les fractions de seconde et la date ne se relit plus
    func setBirthDate(_ date: Date) {
        
        birthDate = GoalDay.startOfDay(date)
        
    }
    
    //MARK: F11(calculer l'objectif calorique) helpers
    
    //Objectif calculé depuis le profil et la dernière pesée ; profil incomplet : erreur avec les champs manquants
    func calorieEstimate(on db: any Database) async throws -> GoalEstimateResponseDTO {
        
        let weightKg = try await latestWeightKg(on: db)
        var missing: [ProfileField] = []
        
        if birthDate == nil { missing.append(.birthDate) }
        if heightCm == nil { missing.append(.heightCm) }
        if weightKg == nil { missing.append(.weightKg) }
        if activityLevel == nil { missing.append(.activityLevel) }
        
        guard missing.isEmpty, let birthDate, let heightCm, let weightKg, let activityLevel else {
            
            throw GoalError.incompleteProfile(missing)
            
        }
        
        // Objectif de santé non choisi : maintien (ADR-0010)
        return CalorieGoalCalculator.estimate(
            weightKg: weightKg,
            heightCm: heightCm,
            age: CalorieGoalCalculator.age(birthDate: birthDate),
            gender: gender,
            activityLevel: activityLevel,
            healthGoal: healthGoal ?? .maintain
        )
        
    }
    
    //Recalculer l'objectif du jour s'il suit le mode automatique (profil ou poids modifié) ; les jours passés ne changent pas
    func refreshAutoGoal(day: Date, on db: any Database) async throws {
        
        guard let current = try await Goal.query(on: db)
            .filter(\.$user.$id == requireID())
            .filter(\.$startDate <= day)
            .sort(\.$startDate, .descending)
            .first(), current.calorieMode == .auto else { return }
        
        let estimate: GoalEstimateResponseDTO
        
        do {
            
            estimate = try await calorieEstimate(on: db)
            
        } catch GoalError.incompleteProfile {
            
            // Profil devenu incomplet : l'objectif en cours ne change pas
            return
            
        }
        
        guard estimate.dailyCalories != current.dailyCalories else { return }
        
        // Objectif commencé aujourd'hui : remplacé ; sinon, un objectif d'aujourd'hui reprend les autres cibles
        let goal = current.startDate == day ? current : current.copy(from: day)
        goal.dailyCalories = estimate.dailyCalories
        try await goal.save(on: db)
        
    }
    
}
