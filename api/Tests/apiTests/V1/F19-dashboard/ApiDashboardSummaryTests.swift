// Tests de la story api-dashboard-summary (F19) : synthèse complète, exactitude du restant, sans objectif, paramètres invalides, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F19 · api-dashboard-summary : synthèse d'une journée", .serialized)
    struct ApiDashboardSummaryTests {
        
        @Test("La synthèse renvoie le consommé et les macros du jour, les kcal brûlées et minutes du jour de l'iPhone, la semaine du lundi au dimanche, l'objectif, le restant et la dernière séance (200)")
        func testSummaryReturnsDayWeekGoalAndLastActivity() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Jeudi 10/12/2026 à Paris : 350 g d'un aliment à 200 kcal, 10 g de protéines, 30 g de glucides, 5 g de lipides pour 100 g
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                let measure = try await createMeasure(kcal: 200, protein: 10, carbs: 30, fat: 5, grams: 100, on: app.db)
                try await addItem(measure, quantity: 2, to: "breakfast", day: "2026-12-10", for: user, on: app.db)
                try await addItem(measure, quantity: 1.5, to: "lunch", day: "2026-12-10", for: user, on: app.db)
                // Un repas le lendemain : pas compté
                try await addItem(measure, quantity: 1, to: "dinner", day: "2026-12-11", for: user, on: app.db)
                try await createGoal(for: user, day: "2026-12-01", calories: 1800, on: app.db)
                // Lundi ; jeudi 0 h 30 à Paris (sans calories) ; jeudi 18 h 30 à Paris ; vendredi ; lundi suivant (hors semaine)
                try await createActivity(for: user, at: "2026-12-07T17:00:00Z", minutes: 30, calories: 300, on: app.db)
                try await createActivity(for: user, at: "2026-12-09T23:30:00Z", minutes: 20, calories: nil, on: app.db)
                try await createActivity(for: user, at: "2026-12-10T17:30:00Z", minutes: 45, calories: 410, on: app.db)
                try await createActivity(for: user, at: "2026-12-11T08:00:00Z", minutes: 40, calories: 200, on: app.db)
                try await createActivity(for: user, at: "2026-12-14T08:00:00Z", minutes: 60, calories: 500, on: app.db)
                
                // Act : agir
                try await app.testing().test(.GET, "/main/me/summary?date=2026-12-10&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try user.requireID()))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let summary = try res.content.decode(SummaryResponseDTO.self)
                    #expect(summary.consumed.kcal == 700 && summary.consumed.protein == 35 && summary.consumed.carbs == 105 && summary.consumed.fat == 17.5)
                    // Jour de l'iPhone : 410 kcal et 65 min (la séance de 0 h 30 compte dans les minutes, sans calories)
                    #expect(summary.burnedKcal == 410 && summary.minutes == 65)
                    #expect(summary.goal == SummaryGoalDTO(dailyCalories: 1800, proteinG: 130, carbsG: 200, fatG: 60, weeklySessions: 4, weeklyActiveMinutes: 180, weeklyBurnedCalories: nil))
                    // 1800 − 700 + 410
                    #expect(summary.remainingKcal == 1510)
                    // Lundi au dimanche : 4 séances, 135 min, 910 kcal ; la dernière jusqu'au jeudi soir est celle de 18 h 30
                    #expect(summary.week == SummaryWeekDTO(sessions: 4, minutes: 135, burnedKcal: 910))
                    #expect(summary.lastActivity?.performedAt == ISO8601DateFormatter().date(from: "2026-12-10T17:30:00Z"))
                    #expect(summary.lastActivity?.activityType.name == "running")
                    
                })
                
            }
        }
        
        @Test("Exactitude : 1 800 kcal d'objectif, 1 200 consommées et 300 brûlées laissent 900 ; une séance sans calories compte dans les séances et les minutes, pas dans les kcal")
        func testRemainingIsGoalMinusConsumedPlusBurned() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // 300 g à 400 kcal pour 100 g ; une séance à 300 kcal et une sans calories
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                let measure = try await createMeasure(kcal: 400, protein: 0, carbs: 0, fat: 0, grams: 100, on: app.db)
                try await addItem(measure, quantity: 3, to: "lunch", day: "2026-12-10", for: user, on: app.db)
                try await createGoal(for: user, day: "2026-12-10", calories: 1800, on: app.db)
                try await createActivity(for: user, at: "2026-12-10T08:00:00Z", minutes: 30, calories: 300, on: app.db)
                try await createActivity(for: user, at: "2026-12-10T12:00:00Z", minutes: 30, calories: nil, on: app.db)
                
                // Act : agir
                try await app.testing().test(.GET, "/main/me/summary?date=2026-12-10&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try user.requireID()))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let summary = try res.content.decode(SummaryResponseDTO.self)
                    #expect(summary.consumed.kcal == 1200 && summary.burnedKcal == 300)
                    #expect(summary.remainingKcal == 900)
                    #expect(summary.minutes == 60)
                    #expect(summary.week == SummaryWeekDTO(sessions: 2, minutes: 60, burnedKcal: 300))
                    
                })
                
            }
        }
        
        @Test("Sans objectif et sans donnée : totaux à zéro, ni objectif, ni restant, ni dernière séance (200)")
        func testSummaryWithoutGoal() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Un compte neuf
                let user = try await createUser(on: app.db)
                
                // Act : agir
                try await app.testing().test(.GET, "/main/me/summary?date=2026-12-10&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try user.requireID()))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let summary = try res.content.decode(SummaryResponseDTO.self)
                    #expect(summary.consumed.kcal == 0 && summary.consumed.protein == 0)
                    #expect(summary.burnedKcal == 0 && summary.minutes == 0)
                    #expect(summary.goal == nil && summary.remainingKcal == nil)
                    #expect(summary.week == SummaryWeekDTO(sessions: 0, minutes: 0, burnedKcal: 0))
                    #expect(summary.lastActivity == nil)
                    
                })
                
            }
        }
        
        @Test("Date mal formée ou fuseau inconnu : 400, le message nomme le champ", arguments: [
            (query: "date=2026-13-40", reason: "Date au format AAAA-MM-JJ"),
            (query: "date=10/12/2026", reason: "Date au format AAAA-MM-JJ"),
            (query: "date=2026-12-10&tz=Mars/Olympus", reason: "Fuseau horaire inconnu")
        ])
        func testInvalidQueryIsRefused(query: String, reason: String) async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                
                // Act : agir
                try await app.testing().test(.GET, "/main/me/summary?\(query)", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try user.requireID()))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .badRequest)
                    let error = try res.content.decode(ErrorResponseDTO.self)
                    #expect(error.reason == reason)
                    
                })
                
            }
        }
        
        @Test("Sans jeton ou avec un jeton expiré : 401 ; les repas, séances et objectif d'un autre compte ne sont jamais comptés")
        func testAccessAndOwnDataOnly() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Kayla n'a rien ; Noah a un repas, une séance et un objectif le même jour
                let kayla = try await createUser(on: app.db)
                let noah = try await createUser(on: app.db, email: "noah@zakfit.app")
                try await createMealTypes(on: app.db)
                let measure = try await createMeasure(kcal: 400, protein: 20, carbs: 20, fat: 20, grams: 100, on: app.db)
                try await addItem(measure, quantity: 1, to: "lunch", day: "2026-12-10", for: noah, on: app.db)
                try await createGoal(for: noah, day: "2026-12-01", calories: 2400, on: app.db)
                try await createActivity(for: noah, at: "2026-12-10T17:30:00Z", minutes: 45, calories: 410, on: app.db)
                
                // Act : agir
                // Assert : vérifier
                // Sans jeton, puis jeton expiré : 401
                for token in [nil, try makeToken(for: try kayla.requireID(), expiration: Date().addingTimeInterval(-60))] {
                    
                    try await app.testing().test(.GET, "/main/me/summary?date=2026-12-10&tz=Europe/Paris", beforeRequest: { req in
                        
                        if let token { req.headers.bearerAuthorization = BearerAuthorization(token: token) }
                        
                    }, afterResponse: { res in
                        
                        #expect(res.status == .unauthorized)
                        
                    })
                    
                }
                
                // Avec le jeton de Kayla : rien de Noah
                try await app.testing().test(.GET, "/main/me/summary?date=2026-12-10&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try kayla.requireID()))
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    let summary = try res.content.decode(SummaryResponseDTO.self)
                    #expect(summary.consumed.kcal == 0 && summary.burnedKcal == 0 && summary.minutes == 0)
                    #expect(summary.goal == nil && summary.lastActivity == nil)
                    #expect(summary.week == SummaryWeekDTO(sessions: 0, minutes: 0, burnedKcal: 0))
                    
                })
                
            }
        }
        
    }
}

extension DatabaseTests.ApiDashboardSummaryTests {
    
    //MARK: F19(consulter le tableau de bord) helpers
    
    //Créer un compte directement en base
    private func createUser(on db: any Database, email: String = "kayla@zakfit.app") async throws -> User {
        
        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"))
        try await user.save(on: db)
        
        return user
        
    }
    
    //Créer les 4 types de repas (liste fixe, remplie par le seed en démo)
    private func createMealTypes(on db: any Database) async throws {
        
        for (order, name) in ["breakfast", "lunch", "dinner", "snack"].enumerated() {
            
            let type = MealType()
            type.name = name
            type.mealOrder = order + 1
            try await type.save(on: db)
            
        }
        
    }
    
    //Créer un aliment (valeurs pour 100 g) et sa portion en grammes
    private func createMeasure(kcal: Double, protein: Double, carbs: Double, fat: Double, grams: Double, on db: any Database) async throws -> FoodMeasure {
        
        let type = FoodType()
        type.name = "plats"
        try await type.save(on: db)
        
        let food = Food()
        food.$foodType.id = try type.requireID()
        food.name = "Plat"
        food.kcal100g = kcal
        food.protein100g = protein
        food.carbs100g = carbs
        food.fat100g = fat
        food.source = .ciqual
        food.ciqualCode = "25000"
        try await food.save(on: db)
        
        let unit = FoodUnit()
        unit.name = "portion"
        try await unit.save(on: db)
        
        let measure = FoodMeasure()
        measure.$food.id = try food.requireID()
        measure.$foodUnit.id = try unit.requireID()
        measure.gramsPerUnit = grams
        try await measure.save(on: db)
        
        return measure
        
    }
    
    //Créer un repas d'un type et d'un jour avec une ligne
    private func addItem(_ measure: FoodMeasure, quantity: Double, to typeName: String, day: String, for user: User, on db: any Database) async throws {
        
        let type = try #require(try await MealType.query(on: db).filter(\.$name == typeName).first())
        
        let meal = Meal()
        meal.$user.id = try user.requireID()
        meal.$mealType.id = try type.requireID()
        meal.date = try GoalDay.day(from: day)
        try await meal.save(on: db)
        
        let item = MealItem()
        item.$id.$meal.id = try meal.requireID()
        item.$id.$foodMeasure.id = try measure.requireID()
        item.quantity = quantity
        try await item.create(on: db)
        
    }
    
    //Créer un objectif manuel avec ses macros et ses objectifs de la semaine (4 séances, 180 min)
    private func createGoal(for user: User, day: String, calories: Int, on db: any Database) async throws {
        
        let goal = Goal()
        goal.$user.id = try user.requireID()
        goal.startDate = try GoalDay.day(from: day)
        goal.calorieMode = .manual
        goal.dailyCalories = calories
        goal.proteinG = 130
        goal.carbsG = 200
        goal.fatG = 60
        goal.weeklySessions = 4
        goal.weeklyActiveMinutes = 180
        try await goal.save(on: db)
        
    }
    
    //Créer une séance de course à un instant donné (ISO 8601, UTC)
    private func createActivity(for user: User, at instant: String, minutes: Int, calories: Int?, on db: any Database) async throws {
        
        let type = try await ActivityType.query(on: db).first() ?? ActivityType()
        
        if type.id == nil {
            
            type.name = "running"
            type.met = 8
            try await type.save(on: db)
            
        }
        
        let activity = Activity()
        activity.$user.id = try user.requireID()
        activity.$activityType.id = try type.requireID()
        activity.performedAt = try #require(ISO8601DateFormatter().date(from: instant))
        activity.durationMin = minutes
        activity.burnedCalories = calories
        try await activity.save(on: db)
        
    }
    
}
