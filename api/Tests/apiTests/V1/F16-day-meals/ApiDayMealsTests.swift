// Tests de la story api-day-meals (F16) : journée et totaux (et jours notés du calendrier), filtres, journée vide, paramètres invalides, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F16 · api-day-meals : repas d'une journée et totaux", .serialized)
    struct ApiDayMealsTests {
        
        @Test("La journée renvoie les repas dans l'ordre, leurs totaux, le total du jour, les kcal brûlées du jour de l'iPhone, l'objectif et le restant (200)")
        func testDayReturnsMealsTotalsAndRemaining() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                let apple = try await createFood("Pomme, crue", kcal: 52, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: apple, on: app.db)
                try await addItem(grams, quantity: 150, to: "lunch", day: "2026-12-12", for: user, on: app.db)
                try await addItem(grams, quantity: 100, to: "breakfast", day: "2026-12-12", for: user, on: app.db)
                try await createGoal(for: user, day: "2026-12-01", calories: 2000, proteinG: 120, on: app.db)
                // Paris (UTC+1) : 11/12 23:30 UTC = 12/12 00:30, compté ; 12/12 23:30 UTC = 13/12 00:30, pas compté ; sans calories : 0
                try await createActivity(for: user, at: "2026-12-11T23:30:00Z", calories: 300, on: app.db)
                try await createActivity(for: user, at: "2026-12-12T10:00:00Z", calories: nil, on: app.db)
                try await createActivity(for: user, at: "2026-12-12T23:30:00Z", calories: 999, on: app.db)
                // Bornes du mois à Paris : 30/11 23:30 UTC = 1er décembre ; 31/12 23:30 UTC = 1er janvier
                try await createActivity(for: user, at: "2026-11-30T23:30:00Z", calories: 100, on: app.db)
                try await createActivity(for: user, at: "2026-12-31T23:30:00Z", calories: 100, on: app.db)
                // Un repas vidé de ses aliments ne donne pas de point
                try await createEmptyMeal(to: "dinner", day: "2026-12-05", for: user, on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.GET, "/main/meals?date=2026-12-12&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let day = try res.content.decode(DayMealsResponseDTO.self)
                    #expect(day.meals.map(\.mealType) == ["breakfast", "lunch"])
                    #expect(day.meals.map(\.total.kcal) == [52, 78])
                    #expect(day.meals.last?.items.first?.foodName == "Pomme, crue" && day.meals.last?.items.first?.quantity == 150)
                    #expect(day.total.kcal == 130 && day.total.carbs == 25)
                    #expect(day.burnedKcal == 300)
                    #expect(day.goal?.dailyCalories == 2000 && day.goal?.proteinG == 120 && day.goal?.fatG == nil)
                    // 2000 − 130 + 300
                    #expect(day.remainingKcal == 2170)
                    
                })
                
                // Act : agir
                // Jours notés de décembre : activité le 1er ; repas le 12 ; activités le 12 et le 13 (heure de Paris) ; rien le 5 ni en janvier
                try await app.testing().test(.GET, "/main/meals/calendar?month=2026-12&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let days = try res.content.decode([CalendarDayResponseDTO].self)
                    #expect(days.map(\.date) == ["2026-12-01", "2026-12-12", "2026-12-13"])
                    #expect(days.first?.hasMeals == false && days[1].hasMeals == true && days[1].hasActivity == true)
                    #expect(days.last?.hasMeals == false && days.last?.hasActivity == true)
                    
                })
                
            }
        }
        
        @Test("Les filtres par type de repas et par calories minimales réduisent la liste ; les totaux et le restant restent ceux de la journée")
        func testFiltersReduceMealsOnly() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                let apple = try await createFood("Pomme, crue", kcal: 52, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: apple, on: app.db)
                try await addItem(grams, quantity: 1000, to: "lunch", day: "2026-12-12", for: user, on: app.db)
                try await addItem(grams, quantity: 100, to: "dinner", day: "2026-12-12", for: user, on: app.db)
                try await createGoal(for: user, day: "2026-12-01", calories: 2000, on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                for (query, expected) in [("mealType=dinner", ["dinner"]), ("minKcal=500", ["lunch"]), ("mealType=dinner&minKcal=500", [])] {
                    
                    // Act : agir
                    try await app.testing().test(.GET, "/main/meals?date=2026-12-12&\(query)", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .ok, "\(query) \(res.body.string)")
                        let day = try res.content.decode(DayMealsResponseDTO.self)
                        #expect(day.meals.map(\.mealType) == expected, "\(query)")
                        #expect(day.total.kcal == 572, "\(query)")
                        #expect(day.remainingKcal == 1428, "\(query)")
                        
                    })
                    
                }
                
            }
        }
        
        @Test("Une journée sans repas renvoie une liste vide, des totaux à zéro et l'objectif du jour")
        func testEmptyDay() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                try await createGoal(for: user, day: "2026-12-01", calories: 1800, on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.GET, "/main/meals?date=2026-12-12&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let day = try res.content.decode(DayMealsResponseDTO.self)
                    #expect(day.meals.isEmpty)
                    #expect(day.total.kcal == 0 && day.total.protein == 0 && day.total.carbs == 0 && day.total.fat == 0)
                    #expect(day.burnedKcal == 0)
                    #expect(day.goal?.dailyCalories == 1800 && day.remainingKcal == 1800)
                    #expect(day.date == (try GoalDay.day(from: "2026-12-12")))
                    
                })
                
            }
        }
        
        @Test("Date ou mois mal formés, fuseau inconnu, type de repas inconnu ou calories minimales négatives ou illisibles : 400, le message nomme le champ")
        func testInvalidQueryIsRefused() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                let token = try makeToken(for: try user.requireID())
                let cases = [
                    ("/main/meals?date=12/12/2026", "Date au format AAAA-MM-JJ"),
                    ("/main/meals?date=2026-12-12&tz=Mars/Olympus", "Fuseau horaire inconnu"),
                    ("/main/meals?date=2026-12-12&mealType=brunch", "Type de repas à choisir dans la liste"),
                    ("/main/meals?date=2026-12-12&minKcal=-1", "Calories minimales : un nombre positif"),
                    ("/main/meals?date=2026-12-12&minKcal=beaucoup", "Calories minimales : un nombre positif"),
                    ("/main/meals/calendar?month=2026-13", "Mois au format AAAA-MM"),
                    ("/main/meals/calendar?month=2026-12&tz=Mars/Olympus", "Fuseau horaire inconnu")
                ]
                
                for (query, reason) in cases {
                    
                    // Act : agir
                    try await app.testing().test(.GET, query, beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .badRequest, "\(query)")
                        #expect(res.body.string.contains(reason), "\(query) \(res.body.string)")
                        
                    })
                    
                }
                
            }
        }
        
        @Test("Sans jeton ou avec un jeton expiré : 401 (journée et calendrier) ; les repas, l'objectif et les jours notés d'un autre ne sont jamais renvoyés")
        func testAccessAndOwnMealsOnly() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "autre@zakfit.app")
                try await createMealTypes(on: app.db)
                let apple = try await createFood("Pomme, crue", kcal: 52, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: apple, on: app.db)
                try await addItem(grams, quantity: 100, to: "lunch", day: "2026-12-12", for: other, on: app.db)
                try await createActivity(for: other, at: "2026-12-12T10:00:00Z", calories: 400, on: app.db)
                try await createGoal(for: other, day: "2026-12-01", calories: 2500, on: app.db)
                let token = try makeToken(for: try user.requireID())
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                
                // Act + Assert : sans jeton, puis jeton expiré, sur la journée et sur le calendrier
                for path in ["/main/meals?date=2026-12-12", "/main/meals/calendar?month=2026-12"] {
                    
                    try await app.testing().test(.GET, path, afterResponse: { res in
                        
                        #expect(res.status == .unauthorized, "\(path)")
                        
                    })
                    try await app.testing().test(.GET, path, beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: expired)
                        
                    }, afterResponse: { res in
                        
                        #expect(res.status == .unauthorized, "\(path)")
                        
                    })
                    
                }
                
                // Act + Assert : mes repas seulement ; l'objectif de l'autre n'est jamais pris
                try await app.testing().test(.GET, "/main/meals?date=2026-12-12", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    let day = try res.content.decode(DayMealsResponseDTO.self)
                    #expect(day.meals.isEmpty && day.total.kcal == 0 && day.burnedKcal == 0)
                    #expect(day.goal == nil && day.remainingKcal == nil)
                    
                })
                
                // Act + Assert : le calendrier ne montre jamais les jours notés d'un autre
                try await app.testing().test(.GET, "/main/meals/calendar?month=2026-12", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    let days = try res.content.decode([CalendarDayResponseDTO].self)
                    #expect(days.isEmpty)
                    
                })
                
            }
        }
        
    }
}

extension DatabaseTests.ApiDayMealsTests {
    
    //MARK: F16(consulter les repas du jour) helpers
    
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
    
    //Créer un aliment Ciqual (macros de la pomme : 0,3 g de protéines, 10 g de glucides, 0,2 g de lipides pour 100 g)
    private func createFood(_ name: String, kcal: Double, on db: any Database) async throws -> Food {
        
        let type = FoodType()
        type.name = "fruits"
        try await type.save(on: db)
        
        let food = Food()
        food.$foodType.id = try type.requireID()
        food.name = name
        food.kcal100g = kcal
        food.protein100g = 0.3
        food.carbs100g = 10
        food.fat100g = 0.2
        food.source = .ciqual
        food.ciqualCode = "13000"
        try await food.save(on: db)
        
        return food
        
    }
    
    //Ajouter une mesure à un aliment (l'unité est créée au besoin)
    private func addMeasure(_ unitName: String, grams: Double, to food: Food, on db: any Database) async throws -> FoodMeasure {
        
        let unit = FoodUnit()
        unit.name = unitName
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
    
    //Créer un repas sans aliment (repas vidé)
    private func createEmptyMeal(to typeName: String, day: String, for user: User, on db: any Database) async throws {
        
        let type = try #require(try await MealType.query(on: db).filter(\.$name == typeName).first())
        
        let meal = Meal()
        meal.$user.id = try user.requireID()
        meal.$mealType.id = try type.requireID()
        meal.date = try GoalDay.day(from: day)
        try await meal.save(on: db)
        
    }
    
    //Créer un objectif manuel directement en base
    private func createGoal(for user: User, day: String, calories: Int, proteinG: Int? = nil, on db: any Database) async throws {
        
        let goal = Goal()
        goal.$user.id = try user.requireID()
        goal.startDate = try GoalDay.day(from: day)
        goal.calorieMode = .manual
        goal.dailyCalories = calories
        goal.proteinG = proteinG
        try await goal.save(on: db)
        
    }
    
    //Créer une séance à un instant donné (ISO 8601, UTC)
    private func createActivity(for user: User, at instant: String, calories: Int?, on db: any Database) async throws {
        
        let type = try await ActivityType.query(on: db).first() ?? ActivityType()
        
        if type.id == nil {
            
            type.name = "Course"
            type.met = 8
            try await type.save(on: db)
            
        }
        
        let activity = Activity()
        activity.$user.id = try user.requireID()
        activity.$activityType.id = try type.requireID()
        activity.performedAt = try #require(ISO8601DateFormatter().date(from: instant))
        activity.durationMin = 30
        activity.burnedCalories = calories
        try await activity.save(on: db)
        
    }
    
}
