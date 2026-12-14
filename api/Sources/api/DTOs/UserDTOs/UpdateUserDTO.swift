// Données envoyées par le Profil : seuls les champs envoyés changent ; un poids crée une pesée.

import Vapor

struct UpdateUserDTO: Content, Validatable {
    
    var firstName: String?
    var lastName: String?
    var email: String?
    var birthDate: Date?
    var gender: Gender?
    var heightCm: Int?
    var weightKg: Double?
    var activityLevel: ActivityLevel?
    var healthGoal: HealthGoal?
    var dietaryRestriction: DietaryRestriction?
    var nutritionPlan: NutritionPlan?
    
    // Orientation nutritionnelle envoyée à null : on l'efface (absente : on n'y touche pas)
    var clearsNutritionPlan = false
    
    enum CodingKeys: String, CodingKey {
        
        case firstName, lastName, email, birthDate, gender, heightCm, weightKg, activityLevel, healthGoal, dietaryRestriction, nutritionPlan
        
    }
    
    init(firstName: String? = nil, lastName: String? = nil, email: String? = nil, birthDate: Date? = nil, gender: Gender? = nil,
         heightCm: Int? = nil, weightKg: Double? = nil, activityLevel: ActivityLevel? = nil, healthGoal: HealthGoal? = nil,
         dietaryRestriction: DietaryRestriction? = nil, nutritionPlan: NutritionPlan? = nil) {
             
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.birthDate = birthDate
        self.gender = gender
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.activityLevel = activityLevel
        self.healthGoal = healthGoal
        self.dietaryRestriction = dietaryRestriction
        self.nutritionPlan = nutritionPlan
        
    }
    
    init(from decoder: any Decoder) throws {
        
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        firstName = try container.decodeIfPresent(String.self, forKey: .firstName)
        lastName = try container.decodeIfPresent(String.self, forKey: .lastName)
        email = try container.decodeIfPresent(String.self, forKey: .email)
        birthDate = try container.decodeIfPresent(Date.self, forKey: .birthDate)
        gender = try container.decodeIfPresent(Gender.self, forKey: .gender)
        heightCm = try container.decodeIfPresent(Int.self, forKey: .heightCm)
        weightKg = try container.decodeIfPresent(Double.self, forKey: .weightKg)
        activityLevel = try container.decodeIfPresent(ActivityLevel.self, forKey: .activityLevel)
        healthGoal = try container.decodeIfPresent(HealthGoal.self, forKey: .healthGoal)
        dietaryRestriction = try container.decodeIfPresent(DietaryRestriction.self, forKey: .dietaryRestriction)
        nutritionPlan = try container.decodeIfPresent(NutritionPlan.self, forKey: .nutritionPlan)
        clearsNutritionPlan = container.contains(.nutritionPlan) && nutritionPlan == nil
        
    }
    
    // Mêmes règles qu'à l'inscription, toutes facultatives : chaque message nomme le champ à corriger
    static func validations(_ validations: inout Validations) {
        
        validations.add("firstName", as: String.self, is: .notBlank && .count(...50), required: false, customFailureDescription: "Prénom obligatoire (50 caractères au maximum)")
        validations.add("lastName", as: String.self, is: .notBlank && .count(...50), required: false, customFailureDescription: "Nom obligatoire (50 caractères au maximum)")
        validations.add("email", as: String.self, is: .email && .count(...255), required: false, customFailureDescription: "E-mail au format nom@exemple.fr (255 caractères au maximum)")
        validations.add("birthDate", as: Date.self, is: .ageBetween15And100, required: false, customFailureDescription: "Date de naissance pour un âge entre 15 et 100 ans")
        validations.add("gender", as: String.self, is: .in(Gender.allCases.map(\.rawValue)), required: false, customFailureDescription: "Genre à choisir dans la liste")
        validations.add("heightCm", as: Int.self, is: .range(100...250), required: false, customFailureDescription: "Taille entre 100 et 250 cm")
        validations.add("weightKg", as: Double.self, is: .range(30...300), required: false, customFailureDescription: "Poids entre 30 et 300 kg")
        validations.add("activityLevel", as: String.self, is: .in(ActivityLevel.allCases.map(\.rawValue)), required: false, customFailureDescription: "Niveau d'activité à choisir dans la liste")
        validations.add("healthGoal", as: String.self, is: .in(HealthGoal.allCases.map(\.rawValue)), required: false, customFailureDescription: "Objectif de santé à choisir : perte, maintien ou prise de masse")
        validations.add("dietaryRestriction", as: String.self, is: .in(DietaryRestriction.allCases.map(\.rawValue)), required: false, customFailureDescription: "Restriction alimentaire à choisir dans la liste")
        validations.add("nutritionPlan", as: String.self, is: .in(NutritionPlan.allCases.map(\.rawValue)), required: false, customFailureDescription: "Orientation nutritionnelle à choisir dans la liste")
        
    }
    
    // E-mail enregistré en minuscules, sans espaces autour
    var normalizedEmail: String? {
        
        email?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
    }
    
    // Reporter sur le compte les seuls champs envoyés
    func apply(to user: User) {
        
        if let firstName { user.firstName = firstName.trimmingCharacters(in: .whitespacesAndNewlines) }
        if let lastName { user.lastName = lastName.trimmingCharacters(in: .whitespacesAndNewlines) }
        if let normalizedEmail { user.email = normalizedEmail }
        if let birthDate { user.setBirthDate(birthDate) }
        if let gender { user.gender = gender }
        if let heightCm { user.heightCm = heightCm }
        if let activityLevel { user.activityLevel = activityLevel }
        if let healthGoal { user.healthGoal = healthGoal }
        if let dietaryRestriction { user.dietaryRestriction = dietaryRestriction }
        if let nutritionPlan { user.nutritionPlan = nutritionPlan }
        if clearsNutritionPlan { user.nutritionPlan = nil }
        
    }
    
}
