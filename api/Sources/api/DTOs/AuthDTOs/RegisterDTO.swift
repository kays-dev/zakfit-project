// Données envoyées par l'inscription (« Crée ton compte » + les 5 étapes de l'onboarding).

import Vapor

struct RegisterDTO: Content, Validatable {
    
    var firstName: String
    var lastName: String
    var email: String
    var password: String
    var birthDate: Date
    var heightCm: Int
    var weightKg: Double
    var activityLevel: ActivityLevel
    var dietaryRestriction: DietaryRestriction
    var healthGoal: HealthGoal
    var targetWeightKg: Double?
    
    // Règles de l'inscription : chaque message nomme le champ à corriger
    static func validations(_ validations: inout Validations) {
        
        validations.add("firstName", as: String.self, is: .notBlank && .count(...50), customFailureDescription: "Prénom obligatoire (50 caractères au maximum)")
        validations.add("lastName", as: String.self, is: .notBlank && .count(...50), customFailureDescription: "Nom obligatoire (50 caractères au maximum)")
        validations.add("email", as: String.self, is: .email && .count(...255), customFailureDescription: "E-mail au format nom@exemple.fr (255 caractères au maximum)")
        validations.add("password", as: String.self, is: .count(8...), customFailureDescription: "Mot de passe de 8 caractères au minimum")
        validations.add("birthDate", as: Date.self, is: .ageBetween15And100, customFailureDescription: "Date de naissance pour un âge entre 15 et 100 ans")
        validations.add("heightCm", as: Int.self, is: .range(100...250), customFailureDescription: "Taille entre 100 et 250 cm")
        validations.add("weightKg", as: Double.self, is: .range(30...300), customFailureDescription: "Poids entre 30 et 300 kg")
        validations.add("activityLevel", as: String.self, is: .in(ActivityLevel.allCases.map(\.rawValue)), customFailureDescription: "Niveau d'activité à choisir dans la liste")
        validations.add("dietaryRestriction", as: String.self, is: .in(DietaryRestriction.allCases.map(\.rawValue)), customFailureDescription: "Restriction alimentaire à choisir dans la liste")
        validations.add("healthGoal", as: String.self, is: .in(HealthGoal.allCases.map(\.rawValue)), customFailureDescription: "Objectif de santé à choisir : perte, maintien ou prise de masse")
        validations.add("targetWeightKg", as: Double.self, is: .range(30...300), required: false, customFailureDescription: "Poids visé entre 30 et 300 kg")
        
    }
    
    // E-mail enregistré en minuscules, sans espaces autour
    var normalizedEmail: String {
        
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
    }
    
    func toModel(passwordHash: String) -> User {
        
        let user = User(firstName: firstName, lastName: lastName, email: normalizedEmail, passwordHash: passwordHash, gender: .unspecified, dietaryRestriction: dietaryRestriction)
        user.setBirthDate(birthDate)
        user.heightCm = heightCm
        user.activityLevel = activityLevel
        user.healthGoal = healthGoal
        
        return user
        
    }
    
}

extension Validator where T == String {
    
    // Texte qui n'est pas fait que d'espaces
    static var notBlank: Validator<String> {
        
        .custom("non vide") { value in
            
            !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            
        }
        
    }
    
}

extension Validator where T == Date {
    
    // Âge entre 15 et 100 ans à la date du jour (règle du compte)
    static var ageBetween15And100: Validator<Date> {
        
        .custom("âge entre 15 et 100 ans") { birthDate in
            
            (15...100).contains(CalorieGoalCalculator.age(birthDate: birthDate))
            
        }
        
    }
    
}
