// Tests de la story api-meals-day-range (B08) : un repas enregistré à une heure de la journée (12:30) est trouvé par les repas du jour, l'ajout, le déplacement, le Résumé et l'Historique ; bornes de la journée.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("B08 · api-meals-day-range : repas cherchés sur toute la journée", .serialized)
    struct ApiMealsDayRangeTests {
        
        @Test("Les repas du 12 incluent un repas à 12:30 ; un repas de la veille à 23:59, du lendemain à 00:00 ou d'un autre utilisateur n'est pas pris")
        func testDayMealsTakeWholeDay() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let lunch = try await createMeal(user: user, type: "lunch", at: time("2026-12-12", hours: 12.5), lines: [(grams, 100)], on: app.db)
                _ = try await createMeal(user: user, type: "dinner", at: time("2026-12-11", hours: 23 + 59 / 60), lines: [(grams, 50)], on: app.db)
                _ = try await createMeal(user: user, type: "breakfast", at: time("2026-12-13", hours: 0), lines: [(grams, 50)], on: app.db)
                _ = try await createMeal(user: other, type: "snack", at: time("2026-12-12", hours: 16), lines: [(grams, 50)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.GET, "/main/meals?date=2026-12-12&tz=UTC", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let day = try res.content.decode(DayMealsResponseDTO.self)
                    let lunchID = try lunch.requireID()
                    #expect(day.meals.map(\.id) == [lunchID])
                    #expect(day.total.kcal == 134)
                    
                })
                
            }
        }
        
        @Test("Un ajout le 12 au déjeuner rejoint le déjeuner enregistré à 12:30 : aucun second repas")
        func testAddJoinsMealAtAnHour() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let lunch = try await createMeal(user: user, type: "lunch", at: time("2026-12-12", hours: 12.5), lines: [(grams, 100)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.POST, "/main/meals/items", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(AddMealItemDTO(mealType: "lunch", day: "2026-12-12", foodMeasureId: try grams.requireID(), quantity: 50))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .created, "\(res.body.string)")
                    let meal = try res.content.decode(MealResponseDTO.self)
                    let lunchID = try lunch.requireID()
                    #expect(meal.id == lunchID)
                    #expect(meal.items.map(\.quantity) == [150])
                    
                })
                
                #expect(try await Meal.query(on: app.db).count() == 1)
                
            }
        }
        
        @Test("Un ajout le 12 au déjeuner ne rejoint jamais le déjeuner d'un autre utilisateur enregistré à 12:30 : un nouveau repas est créé à minuit, celui de l'autre reste intact")
        func testAddNeverJoinsOthersMeal() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let othersLunch = try await createMeal(user: other, type: "lunch", at: time("2026-12-12", hours: 12.5), lines: [(grams, 100)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.POST, "/main/meals/items", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(AddMealItemDTO(mealType: "lunch", day: "2026-12-12", foodMeasureId: try grams.requireID(), quantity: 50))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .created, "\(res.body.string)")
                    let meal = try res.content.decode(MealResponseDTO.self)
                    let othersID = try othersLunch.requireID()
                    let midnight = try GoalDay.day(from: "2026-12-12")
                    #expect(meal.id != othersID && meal.date == midnight)
                    
                })
                
                let othersItems = try await MealItem.query(on: app.db).filter(\.$id.$meal.$id == othersLunch.requireID()).all()
                #expect(othersItems.map(\.quantity) == [100])
                #expect(try await Meal.query(on: app.db).count() == 2)
                
            }
        }
        
        @Test("Une ligne déplacée vers le dîner rejoint le dîner du même jour enregistré à 19:45")
        func testMoveJoinsMealAtAnHour() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let lunch = try await createMeal(user: user, type: "lunch", at: time("2026-12-12", hours: 12.5), lines: [(grams, 100)], on: app.db)
                let dinner = try await createMeal(user: user, type: "dinner", at: time("2026-12-12", hours: 19.75), lines: [(grams, 30)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.PATCH, "/main/meals/\(try lunch.requireID())/items/\(try grams.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(EditMealItemDTO(quantity: 100, foodMeasureId: nil, mealType: "dinner"))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let meal = try res.content.decode(MealResponseDTO.self)
                    let dinnerID = try dinner.requireID()
                    #expect(meal.id == dinnerID)
                    #expect(meal.items.map(\.quantity) == [130])
                    
                })
                
                // Le déjeuner vidé est supprimé : il reste le dîner
                #expect(try await Meal.query(on: app.db).count() == 1)
                
            }
        }
        
        @Test("Le Résumé et l'Historique comptent les repas enregistrés à une heure : deux repas du même jour (07:30 et 12:30) font un seul jour")
        func testSummaryAndHistoryCountWholeDay() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Petit-déjeuner à 07:30 (100 g) et déjeuner à 12:30 (50 g) : 150 g à 134 kcal pour 100 g = 201 kcal
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                _ = try await createMeal(user: user, type: "breakfast", at: time("2026-12-12", hours: 7.5), lines: [(grams, 100)], on: app.db)
                _ = try await createMeal(user: user, type: "lunch", at: time("2026-12-12", hours: 12.5), lines: [(grams, 50)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.GET, "/main/me/summary?date=2026-12-12&tz=UTC", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let summary = try res.content.decode(SummaryResponseDTO.self)
                    #expect(summary.consumed.kcal == 201)
                    
                })
                
                // Act : agir
                try await app.testing().test(.GET, "/main/me/history?from=2026-12-11&to=2026-12-13&tz=UTC", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let history = try res.content.decode(HistoryResponseDTO.self)
                    let twelfth = try #require(history.days.first { $0.date == "2026-12-12" })
                    #expect(twelfth.meals == 2 && twelfth.consumed.kcal == 201)
                    #expect(history.days.filter { $0.date != "2026-12-12" }.allSatisfy { $0.meals == 0 })
                    
                })
                
            }
        }
        
    }
}

extension DatabaseTests.ApiMealsDayRangeTests {
    
    //MARK: B08(repas sur toute la journée) helpers
    
    //Créer un compte directement en base
    private func createUser(on db: any Database, email: String = "kayla@zakfit.app") async throws -> User {
        
        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"))
        try await user.save(on: db)
        
        return user
        
    }
    
    //Créer un aliment : Ciqual sans créateur, personnalisé avec un créateur
    private func createFood(_ name: String, kcal: Double, owner: User? = nil, on db: any Database) async throws -> Food {
        
        let type = try await FoodType.query(on: db).first() ?? FoodType()
        
        if type.id == nil {
            
            type.name = "eggs"
            try await type.save(on: db)
            
        }
        
        let food = Food()
        food.$foodType.id = try type.requireID()
        food.$user.id = try owner?.requireID()
        food.name = name
        food.kcal100g = kcal
        food.protein100g = 12
        food.carbs100g = 1
        food.fat100g = 10
        food.source = owner == nil ? .ciqual : .custom
        // Un aliment Ciqual a son code (règle de la base)
        food.ciqualCode = owner == nil ? String(name.unicodeScalars.reduce(0) { ($0 * 31 + Int($1.value)) % 100_000 }) : nil
        try await food.save(on: db)
        
        return food
        
    }
    
    //Ajouter une mesure à un aliment (l'unité est créée au besoin)
    private func addMeasure(_ unitName: String, grams: Double, to food: Food, on db: any Database) async throws -> FoodMeasure {
        
        let unit = try await FoodUnit.query(on: db).filter(\.$name == unitName).first() ?? FoodUnit()
        
        if unit.id == nil {
            
            unit.name = unitName
            try await unit.save(on: db)
            
        }
        
        let measure = FoodMeasure()
        measure.$food.id = try food.requireID()
        measure.$foodUnit.id = try unit.requireID()
        measure.gramsPerUnit = grams
        try await measure.save(on: db)
        
        return measure
        
    }
    
    //Créer un repas à un instant donné et ses lignes (le type est créé au besoin)
    private func createMeal(user: User, type name: String, at date: Date, lines: [(FoodMeasure, Double)], on db: any Database) async throws -> Meal {
        
        let type = try await MealType.query(on: db).filter(\.$name == name).first() ?? MealType()
        
        if type.id == nil {
            
            type.name = name
            type.mealOrder = ["breakfast", "lunch", "dinner", "snack"].firstIndex(of: name).map { $0 + 1 } ?? 1
            try await type.save(on: db)
            
        }
        
        let meal = Meal()
        meal.$user.id = try user.requireID()
        meal.$mealType.id = try type.requireID()
        meal.date = date
        try await meal.save(on: db)
        
        for (measure, quantity) in lines {
            
            let item = MealItem()
            item.$id.$meal.id = try meal.requireID()
            item.$id.$foodMeasure.id = try measure.requireID()
            item.quantity = quantity
            try await item.create(on: db)
            
        }
        
        return meal
        
    }
    
    //Instant d'un jour (AAAA-MM-JJ) à une heure UTC (12.5 : 12:30)
    private func time(_ day: String, hours: Double) throws -> Date {
        
        try GoalDay.day(from: day).addingTimeInterval(hours * 3600)
        
    }
    
}
