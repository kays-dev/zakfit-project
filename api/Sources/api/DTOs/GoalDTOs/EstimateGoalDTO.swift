// Données de l'estimation de l'objectif calorique (étape 5 de l'onboarding) : rien n'est enregistré.

import Vapor

struct EstimateGoalDTO: Content, Validatable {
    
    var birthDate: Date
    var heightCm: Int
    var weightKg: Double
    var activityLevel: ActivityLevel
    var healthGoal: HealthGoal
    
    // Mêmes bornes que l'inscription
    static func validations(_ validations: inout Validations) {
        
        validations.add("birthDate", as: Date.self, is: .ageBetween15And100, customFailureDescription: "Date de naissance pour un âge entre 15 et 100 ans")
        validations.add("heightCm", as: Int.self, is: .range(100...250), customFailureDescription: "Taille entre 100 et 250 cm")
        validations.add("weightKg", as: Double.self, is: .range(30...300), customFailureDescription: "Poids entre 30 et 300 kg")
        validations.add("activityLevel", as: String.self, is: .in(ActivityLevel.allCases.map(\.rawValue)), customFailureDescription: "Niveau d'activité à choisir dans la liste")
        validations.add("healthGoal", as: String.self, is: .in(HealthGoal.allCases.map(\.rawValue)), customFailureDescription: "Objectif de santé à choisir : perte, maintien ou prise de masse")
        
    }
    
}
