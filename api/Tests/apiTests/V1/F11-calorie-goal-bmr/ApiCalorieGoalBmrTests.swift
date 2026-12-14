// Tests de la story api-calorie-goal-bmr (F11) : calcul depuis le profil, objectif de santé, profil incomplet, recalcul et bornes, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F11 · api-calorie-goal-bmr : objectif calculé depuis le profil", .serialized)
    struct ApiCalorieGoalBmrTests {
        
        @Test("Le calcul suit Mifflin-St Jeor × activité, arrondi à 10 kcal (femme, 30 ans, 165 cm, 60 kg, sédentaire : 1 580 kcal) ; perte −15 %, prise de masse +10 %, objectif non choisi = maintien")
        func testEstimateFollowsMifflinStJeor() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let token = try makeToken(for: try user.requireID())
                let cases: [(HealthGoal?, Int)] = [(nil, 1580), (.maintain, 1580), (.lose, 1350), (.gain, 1740)]
                
                for (healthGoal, expected) in cases {
                    
                    user.healthGoal = healthGoal
                    try await user.save(on: app.db)
                    
                    // Act : agir
                    try await app.testing().test(.GET, "/main/goals/estimate", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .ok, "\(res.body.string)")
                        let estimate = try res.content.decode(GoalEstimateResponseDTO.self)
                        #expect(estimate.dailyCalories == expected, "\(String(describing: healthGoal))")
                        #expect(estimate.bound == nil)
                        
                    })
                    
                }
                
                // Assert : vérifier
                // Rien n'est enregistré
                #expect(try await Goal.query(on: app.db).count() == 0)
                
            }
        }
        
        @Test("Profil incomplet : 400, le message nomme les champs et missingFields donne leurs clés ; l'objectif en cours ne change pas")
        func testIncompleteProfileListsMissingFields() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Date de naissance et taille effacées, un objectif automatique d'hier
                let user = try await createUser(on: app.db)
                user.birthDate = nil
                user.heightCm = nil
                try await user.save(on: app.db)
                try await createGoal(for: user, day: day(-1), mode: .auto, calories: 1580, on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.GET, "/main/goals/estimate", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .badRequest)
                    let error = try res.content.decode(ErrorResponseDTO.self)
                    #expect(error.reason == "Calcul automatique impossible, profil incomplet : date de naissance · taille")
                    #expect(error.missingFields == [.birthDate, .heightCm])
                    
                })
                
                // Act : agir
                // Enregistrement en automatique, puis un poids envoyé depuis le profil
                try await app.testing().test(.POST, "/main/goals", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(CreateGoalDTO(startDate: noon(0), calorieMode: .auto), as: .json)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .badRequest)
                    let error = try res.content.decode(ErrorResponseDTO.self)
                    #expect(error.missingFields == [.birthDate, .heightCm])
                    
                })
                try await app.testing().test(.PATCH, "/main/me?date=\(text(day(0)))", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(["weightKg": 70], as: .json)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    
                })
                
                // Assert : vérifier
                // Toujours le seul objectif d'hier, à 1 580 kcal
                let goals = try await Goal.query(on: app.db).all()
                #expect(goals.count == 1 && goals.first?.dailyCalories == 1580)
                
            }
        }
        
        @Test("En automatique, un poids ou un profil modifié recalcule l'objectif du jour (créé puis remplacé), les jours passés ne changent pas ; un objectif manuel n'est jamais recalculé")
        func testProfileChangeRecalculatesTodayGoal() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Objectif automatique d'hier (1 580 kcal) avec des macros
                let user = try await createUser(on: app.db)
                try await createGoal(for: user, day: day(-1), mode: .auto, calories: 1580, proteinG: 120, on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                // Nouveau poids : 70 kg
                try await app.testing().test(.PATCH, "/main/me?date=\(text(day(0)))", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(["weightKg": 70], as: .json)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    
                })
                
                // Assert : vérifier
                // Un objectif d'aujourd'hui (1 420,25 × 1,2 = 1 700 kcal) qui reprend les macros ; celui d'hier intact
                var goals = try await Goal.query(on: app.db).sort(\.$startDate).all()
                #expect(goals.count == 2)
                #expect(goals.first?.dailyCalories == 1580)
                #expect(goals.last?.startDate == day(0) && goals.last?.dailyCalories == 1700 && goals.last?.proteinG == 120 && goals.last?.calorieMode == .auto)
                
                // Act : agir
                // Nouvelle taille le même jour : 175 cm
                try await app.testing().test(.PATCH, "/main/me?date=\(text(day(0)))", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(["heightCm": 175], as: .json)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    
                })
                
                // Assert : vérifier
                // L'objectif d'aujourd'hui est remplacé (1 482,75 × 1,2 = 1 780 kcal), pas de troisième objectif
                goals = try await Goal.query(on: app.db).sort(\.$startDate).all()
                #expect(goals.count == 2 && goals.last?.dailyCalories == 1780)
                
                // Arrange : préparer
                // Un autre compte en mode manuel
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                try await createGoal(for: other, day: day(-1), mode: .manual, calories: 2000, on: app.db)
                
                // Act : agir
                try await app.testing().test(.PATCH, "/main/me?date=\(text(day(0)))", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try other.requireID()))
                    try req.content.encode(["weightKg": 90], as: .json)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    
                })
                
                // Assert : vérifier
                let otherGoals = try await Goal.query(on: app.db).filter(\.$user.$id == other.requireID()).all()
                #expect(otherGoals.count == 1 && otherGoals.first?.dailyCalories == 2000)
                
            }
        }
        
        @Test("Un résultat hors 800–6000 kcal est ramené à la borne et la réponse le signale (bound)")
        func testEstimateIsClampedAndSignalled() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Très petit gabarit (99 ans, 100 cm, 30 kg, sédentaire, perte) et très grand (20 ans, 250 cm, 300 kg, très actif, prise de masse)
                let small = try await createUser(on: app.db, age: 99, heightCm: 100, weightKg: 30, activityLevel: .sedentary, healthGoal: .lose)
                let large = try await createUser(on: app.db, email: "noah@zakfit.app", gender: .male, age: 20, heightCm: 250, weightKg: 300, activityLevel: .veryActive, healthGoal: .gain)
                
                for (user, expected) in [(small, GoalEstimateResponseDTO(dailyCalories: 800, bound: .min)), (large, GoalEstimateResponseDTO(dailyCalories: 6000, bound: .max))] {
                    
                    // Act : agir
                    try await app.testing().test(.GET, "/main/goals/estimate", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try user.requireID()))
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .ok, "\(res.body.string)")
                        let estimate = try res.content.decode(GoalEstimateResponseDTO.self)
                        #expect(estimate.dailyCalories == expected.dailyCalories && estimate.bound == expected.bound)
                        
                    })
                    
                }
                
            }
        }
        
        @Test("Sans jeton ou avec un jeton expiré : 401 ; le calcul et le recalcul utilisent toujours le profil du jeton")
        func testAccessUsesTokenProfile() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Kayla (1 580 kcal) et Noah, homme de 90 kg, avec un objectif automatique
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app", gender: .male, weightKg: 90)
                try await createGoal(for: other, day: day(-1), mode: .auto, calories: 2300, on: app.db)
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                let token = try makeToken(for: try user.requireID())
                
                // Act + Assert
                // Sans jeton, puis jeton expiré : 401
                try await app.testing().test(.GET, "/main/goals/estimate", afterResponse: { res in
                    
                    #expect(res.status == .unauthorized)
                    
                })
                try await app.testing().test(.GET, "/main/goals/estimate", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: expired)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .unauthorized)
                    
                })
                
                // Act + Assert
                // Avec le jeton de Kayla : son profil, jamais celui de Noah
                try await app.testing().test(.GET, "/main/goals/estimate", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok)
                    let estimate = try res.content.decode(GoalEstimateResponseDTO.self)
                    #expect(estimate.dailyCalories == 1580)
                    
                })
                
                // Act : agir
                // Kayla change de poids : l'objectif automatique de Noah ne bouge pas
                try await app.testing().test(.PATCH, "/main/me?date=\(text(day(0)))", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(["weightKg": 65], as: .json)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    
                })
                
                // Assert : vérifier
                let otherGoals = try await Goal.query(on: app.db).filter(\.$user.$id == other.requireID()).all()
                #expect(otherGoals.count == 1 && otherGoals.first?.dailyCalories == 2300)
                
            }
        }
        
    }
}

extension DatabaseTests.ApiCalorieGoalBmrTests {
    
    //MARK: F11(calculer l'objectif calorique) helpers
    
    //Créer un compte complet (par défaut : femme, 30 ans, 165 cm, sédentaire, sans objectif de santé) avec une pesée
    private func createUser(on db: any Database, email: String = "kayla@zakfit.app", gender: Gender = .female, age: Int = 30, heightCm: Int = 165, weightKg: Double = 60, activityLevel: ActivityLevel = .sedentary, healthGoal: HealthGoal? = nil) async throws -> User {
        
        // Anniversaire passé d'un jour : âge en années révolues
        let birthDate = Calendar(identifier: .gregorian).date(byAdding: DateComponents(year: -age, day: -1), to: Date())
        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"), gender: gender)
        if let birthDate { user.setBirthDate(birthDate) }
        user.heightCm = heightCm
        user.activityLevel = activityLevel
        user.healthGoal = healthGoal
        try await user.save(on: db)
        
        let weighIn = WeighIn()
        weighIn.$user.id = try user.requireID()
        weighIn.weightKg = weightKg
        weighIn.weighedAt = Date().addingTimeInterval(-3600)
        try await weighIn.save(on: db)
        
        return user
        
    }
    
    //Créer un objectif directement en base
    private func createGoal(for user: User, day: Date, mode: CalorieMode, calories: Int, proteinG: Int? = nil, on db: any Database) async throws {
        
        let goal = Goal()
        goal.$user.id = try user.requireID()
        goal.startDate = day
        goal.calorieMode = mode
        goal.dailyCalories = calories
        goal.proteinG = proteinG
        try await goal.save(on: db)
        
    }
    
    //Jour à minuit UTC, décalé de n jours par rapport à aujourd'hui
    private func day(_ offset: Int) -> Date {
        
        GoalDay.startOfDay(Date().addingTimeInterval(Double(offset) * 86_400))
        
    }
    
    //Midi UTC du jour (ce que l'app envoie)
    private func noon(_ offset: Int) -> Date {
        
        day(offset).addingTimeInterval(12 * 3600)
        
    }
    
    //Jour au format AAAA-MM-JJ
    private func text(_ date: Date) -> String {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        
        return formatter.string(from: date)
        
    }
    
}
