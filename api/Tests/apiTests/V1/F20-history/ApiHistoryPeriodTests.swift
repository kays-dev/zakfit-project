// Tests de la story api-history-period (F20) : période complète, jours vides et objectif qui change, détail par type, période invalide, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F20 · api-history-period : totaux par jour d'une période", .serialized)
    struct ApiHistoryPeriodTests {
        
        @Test("La période renvoie chaque jour : consommé et macros, nombre de repas, kcal brûlées, minutes et séances du jour de l'iPhone, objectif (200) ; rien d'avant ni d'après la période")
        func testHistoryReturnsEveryDayOfThePeriod() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Semaine du lundi 07/12/2026 à Paris ; 200 kcal, 10 g de protéines, 30 g de glucides, 5 g de lipides pour 100 g
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                let measure = try await createMeasure(kcal: 200, protein: 10, carbs: 30, fat: 5, on: app.db)
                try await addItem(measure, quantity: 2, to: "breakfast", day: "2026-12-10", for: user, on: app.db)
                try await addItem(measure, quantity: 1.5, to: "lunch", day: "2026-12-10", for: user, on: app.db)
                try await addItem(measure, quantity: 1, to: "dinner", day: "2026-12-08", for: user, on: app.db)
                try await createGoal(for: user, day: "2026-12-01", calories: 1800, on: app.db)
                let running = try await createType("running", on: app.db)
                // Jeudi 0 h 30 à Paris (mercredi 23 h 30 UTC) et jeudi 18 h 30 à Paris
                try await createActivity(running, for: user, at: "2026-12-09T23:30:00Z", minutes: 20, calories: 150, on: app.db)
                try await createActivity(running, for: user, at: "2026-12-10T17:30:00Z", minutes: 45, calories: 410, on: app.db)
                // Bornes : dimanche 6 à 23 h 30 UTC est lundi 7 à Paris (compté) ; dimanche 13 à 23 h 30 UTC est lundi 14 (hors période) ; repas des 6 et 14 hors période
                try await createActivity(running, for: user, at: "2026-12-06T23:30:00Z", minutes: 10, calories: 50, on: app.db)
                try await createActivity(running, for: user, at: "2026-12-13T23:30:00Z", minutes: 99, calories: 999, on: app.db)
                try await addItem(measure, quantity: 5, to: "lunch", day: "2026-12-06", for: user, on: app.db)
                try await addItem(measure, quantity: 5, to: "lunch", day: "2026-12-14", for: user, on: app.db)
                
                // Act : agir
                try await app.testing().test(.GET, "/main/me/history?from=2026-12-07&to=2026-12-13&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try user.requireID()))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let history = try res.content.decode(HistoryResponseDTO.self)
                    #expect(history.days.map(\.date) == ["2026-12-07", "2026-12-08", "2026-12-09", "2026-12-10", "2026-12-11", "2026-12-12", "2026-12-13"])
                    let thursday = try #require(history.days.first { $0.date == "2026-12-10" })
                    // 350 g : 700 kcal, 35 g, 105 g, 17,5 g ; deux repas
                    #expect(thursday.consumed.kcal == 700 && thursday.consumed.protein == 35 && thursday.consumed.carbs == 105 && thursday.consumed.fat == 17.5)
                    #expect(thursday.meals == 2)
                    // Les deux séances sont au jeudi de Paris
                    #expect(thursday.burnedKcal == 560 && thursday.minutes == 65 && thursday.sessions == 2)
                    #expect(thursday.goal?.dailyCalories == 1800 && thursday.goal?.weeklyActiveMinutes == 180)
                    let tuesday = try #require(history.days.first { $0.date == "2026-12-08" })
                    #expect(tuesday.consumed.kcal == 200 && tuesday.meals == 1 && tuesday.sessions == 0)
                    // Mercredi : rien (la séance de 23 h 30 UTC est au jeudi)
                    let wednesday = try #require(history.days.first { $0.date == "2026-12-09" })
                    #expect(wednesday.sessions == 0 && wednesday.minutes == 0)
                    // Les bornes de la période dans le fuseau de l'iPhone : la séance de dimanche soir UTC est au lundi 7, rien du lundi 14
                    let firstMonday = try #require(history.days.first)
                    #expect(firstMonday.minutes == 10 && firstMonday.burnedKcal == 50 && firstMonday.meals == 0)
                    #expect(history.days.reduce(0) { $0 + $1.minutes } == 75 && history.days.reduce(0) { $0 + $1.meals } == 3)
                    
                })
                
            }
        }
        
        @Test("Jours vides à zéro ; l'objectif de chaque jour est le dernier commencé ce jour-là ou avant, aucun avant le premier objectif ; une période de 366 jours est acceptée")
        func testEmptyDaysAndGoalOfEachDay() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Un objectif à 1 800 kcal le 02/12, puis à 2 000 kcal le 04/12 ; aucune donnée
                let user = try await createUser(on: app.db)
                try await createGoal(for: user, day: "2026-12-02", calories: 1800, on: app.db)
                try await createGoal(for: user, day: "2026-12-04", calories: 2000, on: app.db)
                
                // Act : agir
                try await app.testing().test(.GET, "/main/me/history?from=2026-12-01&to=2026-12-05&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try user.requireID()))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let history = try res.content.decode(HistoryResponseDTO.self)
                    #expect(history.days.count == 5)
                    #expect(history.days.allSatisfy { $0.consumed.kcal == 0 && $0.meals == 0 && $0.burnedKcal == 0 && $0.minutes == 0 && $0.sessions == 0 && $0.types.isEmpty })
                    // 01 : pas encore d'objectif ; 02 et 03 : 1 800 ; 04 et 05 : 2 000
                    #expect(history.days.map { $0.goal?.dailyCalories } == [nil, 1800, 1800, 2000, 2000])
                    
                })
                
                // Act : agir
                // Une année bissextile entière : 366 jours, la limite haute
                try await app.testing().test(.GET, "/main/me/history?from=2024-01-01&to=2024-12-31&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try user.requireID()))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let year = try res.content.decode(HistoryResponseDTO.self)
                    #expect(year.days.count == 366)
                    
                })
                
            }
        }
        
        @Test("Par type, du plus long au plus court : minutes et séances ; une séance sans calories compte dans les minutes, pas dans les kcal ; un repas vidé ne compte pas")
        func testTypesOfTheDay() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Le 10/12 : yoga 30 min sans calories, course 45 min à 410 kcal puis 15 min à 100 kcal ; un repas vidé
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                try await createEmptyMeal(to: "lunch", day: "2026-12-10", for: user, on: app.db)
                let running = try await createType("running", on: app.db)
                let yoga = try await createType("yoga", on: app.db)
                try await createActivity(yoga, for: user, at: "2026-12-10T07:00:00Z", minutes: 30, calories: nil, on: app.db)
                try await createActivity(running, for: user, at: "2026-12-10T12:00:00Z", minutes: 45, calories: 410, on: app.db)
                try await createActivity(running, for: user, at: "2026-12-10T17:00:00Z", minutes: 15, calories: 100, on: app.db)
                
                // Act : agir
                try await app.testing().test(.GET, "/main/me/history?from=2026-12-10&to=2026-12-10&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try user.requireID()))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let day = try #require(try res.content.decode(HistoryResponseDTO.self).days.first)
                    #expect(day.types == [
                        HistoryTypeDTO(id: try running.requireID(), name: "running", minutes: 60, sessions: 2),
                        HistoryTypeDTO(id: try yoga.requireID(), name: "yoga", minutes: 30, sessions: 1)
                    ])
                    #expect(day.burnedKcal == 510 && day.minutes == 90 && day.sessions == 3)
                    #expect(day.meals == 0 && day.consumed.kcal == 0)
                    
                })
                
            }
        }
        
        @Test("Période invalide ou fuseau inconnu : 400, le message nomme le problème", arguments: [
            (query: "to=2026-12-10", reason: "Dates au format AAAA-MM-JJ"),
            (query: "from=2026-13-40&to=2026-12-10", reason: "Dates au format AAAA-MM-JJ"),
            (query: "from=2026-12-10&to=2026-12-01", reason: "La fin de la période est avant son début"),
            (query: "from=2025-01-01&to=2026-01-02", reason: "Période d'un an au plus"),
            (query: "from=2026-12-01&to=2026-12-07&tz=Mars/Olympus", reason: "Fuseau horaire inconnu")
        ])
        func testInvalidPeriodIsRefused(query: String, reason: String) async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                
                // Act : agir
                try await app.testing().test(.GET, "/main/me/history?\(query)", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try user.requireID()))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .badRequest)
                    let error = try res.content.decode(ErrorResponseDTO.self)
                    #expect(error.reason == reason)
                    
                })
                
            }
        }
        
        @Test("Sans jeton ou avec un jeton expiré : 401 ; les repas, séances et objectifs d'un autre compte ne sont jamais comptés")
        func testAccessAndOwnDataOnly() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Kayla n'a rien ; Noah a un repas, une séance et un objectif le même jour
                let kayla = try await createUser(on: app.db)
                let noah = try await createUser(on: app.db, email: "noah@zakfit.app")
                try await createMealTypes(on: app.db)
                let measure = try await createMeasure(kcal: 400, protein: 20, carbs: 20, fat: 20, on: app.db)
                try await addItem(measure, quantity: 1, to: "lunch", day: "2026-12-10", for: noah, on: app.db)
                try await createGoal(for: noah, day: "2026-12-01", calories: 2400, on: app.db)
                try await createActivity(try await createType("running", on: app.db), for: noah, at: "2026-12-10T17:30:00Z", minutes: 45, calories: 410, on: app.db)
                let path = "/main/me/history?from=2026-12-07&to=2026-12-13&tz=Europe/Paris"
                
                // Act : agir
                // Assert : vérifier
                // Sans jeton, puis jeton expiré : 401
                for token in [nil, try makeToken(for: try kayla.requireID(), expiration: Date().addingTimeInterval(-60))] {
                    
                    try await app.testing().test(.GET, path, beforeRequest: { req in
                        
                        if let token { req.headers.bearerAuthorization = BearerAuthorization(token: token) }
                        
                    }, afterResponse: { res in
                        
                        #expect(res.status == .unauthorized)
                        
                    })
                    
                }
                
                // Avec le jeton de Kayla : 7 jours vides, rien de Noah
                try await app.testing().test(.GET, path, beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: try makeToken(for: try kayla.requireID()))
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    let history = try res.content.decode(HistoryResponseDTO.self)
                    #expect(history.days.count == 7)
                    #expect(history.days.allSatisfy { $0.consumed.kcal == 0 && $0.meals == 0 && $0.sessions == 0 && $0.goal == nil })
                    
                })
                
            }
        }
        
    }
}

extension DatabaseTests.ApiHistoryPeriodTests {
    
    //MARK: F20(consulter l'historique) helpers
    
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
    
    //Créer un aliment (valeurs pour 100 g) et sa portion de 100 g
    private func createMeasure(kcal: Double, protein: Double, carbs: Double, fat: Double, on db: any Database) async throws -> FoodMeasure {
        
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
        measure.gramsPerUnit = 100
        try await measure.save(on: db)
        
        return measure
        
    }
    
    //Créer un repas d'un type et d'un jour, sans aliment
    @discardableResult
    private func createEmptyMeal(to typeName: String, day: String, for user: User, on db: any Database) async throws -> Meal {
        
        let type = try #require(try await MealType.query(on: db).filter(\.$name == typeName).first())
        
        let meal = Meal()
        meal.$user.id = try user.requireID()
        meal.$mealType.id = try type.requireID()
        meal.date = try GoalDay.day(from: day)
        try await meal.save(on: db)
        
        return meal
        
    }
    
    //Créer un repas d'un type et d'un jour avec une ligne
    private func addItem(_ measure: FoodMeasure, quantity: Double, to typeName: String, day: String, for user: User, on db: any Database) async throws {
        
        let meal = try await createEmptyMeal(to: typeName, day: day, for: user, on: db)
        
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
    
    //Créer un type de sport
    private func createType(_ name: String, on db: any Database) async throws -> ActivityType {
        
        let type = ActivityType()
        type.name = name
        type.met = 8
        try await type.save(on: db)
        
        return type
        
    }
    
    //Créer une séance d'un type à un instant donné (ISO 8601, UTC)
    private func createActivity(_ type: ActivityType, for user: User, at instant: String, minutes: Int, calories: Int?, on db: any Database) async throws {
        
        let activity = Activity()
        activity.$user.id = try user.requireID()
        activity.$activityType.id = try type.requireID()
        activity.performedAt = try #require(ISO8601DateFormatter().date(from: instant))
        activity.durationMin = minutes
        activity.burnedCalories = calories
        try await activity.save(on: db)
        
    }
    
}
