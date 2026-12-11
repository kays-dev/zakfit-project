// Données envoyées par l'écran Objectifs : un objectif qui s'applique à partir du jour indiqué (le jour de l'iPhone).

import Vapor

struct CreateGoalDTO: Content, Validatable {
    
    // Jour de début, envoyé par l'app à midi UTC (même jour partout)
    var startDate: Date
    var calorieMode: CalorieMode
    // Obligatoire en mode manuel ; calculé par l'API en mode automatique
    var dailyCalories: Int?
    var proteinG: Int?
    var carbsG: Int?
    var fatG: Int?
    var weeklySessions: Int?
    var weeklyBurnedCalories: Int?
    var weeklyActiveMinutes: Int?
    var targetWeightKg: Double?
    var targetDate: Date?
    
    // Bornes du dictionnaire : chaque message nomme le champ à corriger
    static func validations(_ validations: inout Validations) {
        
        validations.add("startDate", as: Date.self, is: .valid, customFailureDescription: "Date de début obligatoire (date ISO 8601)")
        validations.add("calorieMode", as: String.self, is: .in(CalorieMode.allCases.map(\.rawValue)), customFailureDescription: "Mode calorique à choisir : automatique ou manuel")
        validations.add("dailyCalories", as: Int.self, is: .range(800...6000), required: false, customFailureDescription: "Objectif calorique entre 800 et 6000 kcal")
        validations.add("proteinG", as: Int.self, is: .range(0...1000), required: false, customFailureDescription: "Protéines entre 0 et 1000 g")
        validations.add("carbsG", as: Int.self, is: .range(0...1000), required: false, customFailureDescription: "Glucides entre 0 et 1000 g")
        validations.add("fatG", as: Int.self, is: .range(0...1000), required: false, customFailureDescription: "Lipides entre 0 et 1000 g")
        validations.add("weeklySessions", as: Int.self, is: .range(0...21), required: false, customFailureDescription: "Séances par semaine entre 0 et 21")
        validations.add("weeklyBurnedCalories", as: Int.self, is: .range(0...20000), required: false, customFailureDescription: "Calories brûlées par semaine entre 0 et 20000 kcal")
        validations.add("weeklyActiveMinutes", as: Int.self, is: .range(0...10080), required: false, customFailureDescription: "Minutes d'activité par semaine entre 0 et 10080")
        validations.add("targetWeightKg", as: Double.self, is: .range(30...300), required: false, customFailureDescription: "Poids visé entre 30 et 300 kg")
        
    }
    
    // Jour de début ramené à minuit UTC (colonne DATE)
    var startDay: Date {
        
        GoalDay.startOfDay(startDate)
        
    }
    
}
