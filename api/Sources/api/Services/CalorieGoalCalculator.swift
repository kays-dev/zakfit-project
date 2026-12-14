// Calcul de l'objectif calorique automatique (ADR-0007) : BMR de Mifflin-St Jeor × activité, ajusté selon l'objectif de santé.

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
    
    //Âge en années révolues à une date donnée (aujourd'hui par défaut), compté en UTC depuis le jour de naissance (celui qui est enregistré)
    static func age(birthDate: Date, at date: Date = Date()) -> Int {
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        
        return calendar.dateComponents([.year], from: calendar.startOfDay(for: birthDate), to: date).year ?? 0
        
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
