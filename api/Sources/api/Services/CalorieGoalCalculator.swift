// Calcul de l'objectif calorique automatique (ADR-0007) : BMR de Mifflin-St Jeor × activité, ajusté selon l'objectif de santé.

import Fluent
import Foundation

struct CalorieGoalCalculator {
    
    // Bornes de goals.daily_calories (MPD)
    static let minimumCalories = 800
    static let maximumCalories = 6000
    
    //Calculer les calories du jour, arrondies à 10 kcal et ramenées entre 800 et 6000
    static func dailyCalories(weightKg: Double, heightCm: Int, age: Int, gender: Gender, activityLevel: ActivityLevel, healthGoal: HealthGoal) -> Int {
        
        estimate(weightKg: weightKg, heightCm: heightCm, age: age, gender: gender, activityLevel: activityLevel, healthGoal: healthGoal).dailyCalories
        
    }
    
    //Même calcul, en disant si le résultat a été ramené à une borne
    static func estimate(weightKg: Double, heightCm: Int, age: Int, gender: Gender, activityLevel: ActivityLevel, healthGoal: HealthGoal) -> GoalEstimateResponseDTO {
        
        let bmr = 10 * weightKg + 6.25 * Double(heightCm) - 5 * Double(age) + genderOffset(for: gender)
        let needs = bmr * activityFactor(for: activityLevel) * (1 + goalAdjustment(for: healthGoal))
        let rounded = Int((needs / 10).rounded()) * 10
        
        if rounded < minimumCalories { return GoalEstimateResponseDTO(dailyCalories: minimumCalories, bound: .min) }
        if rounded > maximumCalories { return GoalEstimateResponseDTO(dailyCalories: maximumCalories, bound: .max) }
        
        return GoalEstimateResponseDTO(dailyCalories: rounded)
        
    }
    
    //Âge en années révolues à une date donnée (aujourd'hui par défaut), compté en UTC
    static func age(birthDate: Date, at date: Date = Date()) -> Int {
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        
        return calendar.dateComponents([.year], from: birthDate, to: date).year ?? 0
        
    }
    
}

extension CalorieGoalCalculator {
    
    //MARK: F04(calcul de l'objectif calorique) helpers
    
    //Constante s de la formule : +5 homme, −161 femme, −78 non précisé (moyenne des deux)
    private static func genderOffset(for gender: Gender) -> Double {
        
        switch gender {
            
        case .male : 5
        case .female : -161
        case .unspecified : -78
            
        }
        
    }
    
    //Facteur d'activité appliqué au BMR
    private static func activityFactor(for level: ActivityLevel) -> Double {
        
        switch level {
            
        case .sedentary : 1.2
        case .light : 1.375
        case .moderate : 1.55
        case .active : 1.725
        case .veryActive : 1.9
            
        }
        
    }
    
    //Ajustement selon l'objectif de santé : −15 % pour perdre, +10 % pour prendre de la masse
    private static func goalAdjustment(for goal: HealthGoal) -> Double {
        
        switch goal {
            
        case .lose : -0.15
        case .maintain : 0
        case .gain : 0.10
            
        }
        
    }
    
}

extension User {
    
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

extension Goal {
    
    //Même objectif, à partir d'un autre jour
    func copy(from day: Date) -> Goal {
        
        let goal = Goal()
        goal.$user.id = $user.id
        goal.startDate = day
        goal.calorieMode = calorieMode
        goal.dailyCalories = dailyCalories
        goal.proteinG = proteinG
        goal.carbsG = carbsG
        goal.fatG = fatG
        goal.weeklySessions = weeklySessions
        goal.weeklyBurnedCalories = weeklyBurnedCalories
        goal.weeklyActiveMinutes = weeklyActiveMinutes
        goal.targetWeightKg = targetWeightKg
        goal.targetDate = targetDate
        
        return goal
        
    }
    
}
