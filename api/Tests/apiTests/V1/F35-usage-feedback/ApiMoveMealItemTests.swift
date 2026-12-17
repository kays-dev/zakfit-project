// Tests de la story api-move-meal-item (F35) : déplacer une ligne vers un autre repas du même jour (créé au besoin), fusion et repas de départ supprimé, saisie invalide, repas d'un autre, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F35 · api-move-meal-item : déplacer une ligne vers un autre repas", .serialized)
    struct ApiMoveMealItemTests {
        
        @Test("Un autre type de repas déplace la ligne dans le repas de ce type, le même jour, créé au besoin (200) ; le repas de départ garde ses autres lignes")
        func testMoveToNewMeal() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Déjeuner du 12 : 2 œufs et 30 g d'œuf ; pas encore de dîner
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let piece = try await addMeasure("piece", grams: 60, to: egg, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let lunch = try await createMeal(user: user, lines: [(piece, 2), (grams, 30)], on: app.db)
                try await createMealType("dinner", on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.PATCH, "/main/meals/\(try lunch.requireID())/items/\(try piece.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(EditMealItemDTO(quantity: 2, foodMeasureId: nil, mealType: "dinner"))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    // La réponse est le dîner : 2 œufs = 160,8 kcal
                    #expect(res.status == .ok, "\(res.body.string)")
                    let dinner = try res.content.decode(MealResponseDTO.self)
                    let lunchID = try lunch.requireID()
                    #expect(dinner.mealType == "dinner" && dinner.id != lunchID)
                    #expect(dinner.items.map(\.quantity) == [2] && dinner.total.kcal == 160.8)
                    #expect(dinner.date == lunch.date)
                    
                })
                
                // Le déjeuner garde ses 30 g
                let lunchItems = try await MealItem.query(on: app.db).filter(\.$id.$meal.$id == lunch.requireID()).all()
                #expect(lunchItems.map(\.quantity) == [30])
                #expect(try await Meal.query(on: app.db).count() == 2)
                
            }
        }
        
        @Test("Le même aliment dans la même unité déjà dans le repas d'arrivée : les quantités s'additionnent ; le repas de départ vidé est supprimé ; repas et unité peuvent changer ensemble")
        func testMoveMergesAndDeletesEmptyMeal() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Déjeuner : 2 œufs ; dîner : 1 œuf et 30 g ; collation : 50 g
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let piece = try await addMeasure("piece", grams: 60, to: egg, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let lunch = try await createMeal(user: user, lines: [(piece, 2)], on: app.db)
                let dinner = try await createMeal(user: user, type: "dinner", lines: [(piece, 1), (grams, 30)], on: app.db)
                let snack = try await createMeal(user: user, type: "snack", lines: [(grams, 50)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.PATCH, "/main/meals/\(try lunch.requireID())/items/\(try piece.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(EditMealItemDTO(quantity: 2, foodMeasureId: nil, mealType: "dinner"))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    // 1 + 2 œufs au dîner
                    #expect(res.status == .ok, "\(res.body.string)")
                    let updated = try res.content.decode(MealResponseDTO.self)
                    let dinnerID = try dinner.requireID()
                    #expect(updated.id == dinnerID)
                    #expect(updated.items.first { $0.unit == "piece" }?.quantity == 3)
                    
                })
                
                #expect(try await Meal.find(lunch.requireID(), on: app.db) == nil)
                
                // Act : agir
                // Les 50 g de la collation passent au dîner, en pièce (1) : 3 + 1 œufs, collation supprimée
                try await app.testing().test(.PATCH, "/main/meals/\(try snack.requireID())/items/\(try grams.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(EditMealItemDTO(quantity: 1, foodMeasureId: try piece.requireID(), mealType: "dinner"))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let updated = try res.content.decode(MealResponseDTO.self)
                    #expect(updated.items.first { $0.unit == "piece" }?.quantity == 4)
                    #expect(updated.items.first { $0.unit == "g" }?.quantity == 30)
                    
                })
                
                #expect(try await Meal.query(on: app.db).count() == 1)
                
            }
        }
        
        @Test("Un type de repas inconnu, ou une fusion au-delà de 99 999,9, est refusé (400) et rien ne change")
        func testInvalidMoveIsRefused() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let lunch = try await createMeal(user: user, lines: [(grams, 10)], on: app.db)
                let dinner = try await createMeal(user: user, type: "dinner", lines: [(grams, 99_999.9)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                let path = "/main/meals/\(try lunch.requireID())/items/\(try grams.requireID())"
                
                for type in ["brunch", "dinner"] {
                    
                    // Act : agir
                    try await app.testing().test(.PATCH, path, beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        try req.content.encode(EditMealItemDTO(quantity: 10, foodMeasureId: nil, mealType: type))
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .badRequest, "\(type)")
                        let reason = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(reason == "Erreur lors de l'enregistrement des données.")
                        
                    })
                    
                }
                
                // Les deux repas sont intacts
                let lunchItems = try await MealItem.query(on: app.db).filter(\.$id.$meal.$id == lunch.requireID()).all()
                let dinnerItems = try await MealItem.query(on: app.db).filter(\.$id.$meal.$id == dinner.requireID()).all()
                #expect(lunchItems.map(\.quantity) == [10] && dinnerItems.map(\.quantity) == [99_999.9])
                
            }
        }
        
        @Test("La ligne d'un repas d'un autre utilisateur est introuvable (404) et reste dans son repas")
        func testOthersMealIsNotFound() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let piece = try await addMeasure("piece", grams: 60, to: egg, on: app.db)
                let othersLunch = try await createMeal(user: other, lines: [(piece, 2)], on: app.db)
                try await createMealType("dinner", on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.PATCH, "/main/meals/\(try othersLunch.requireID())/items/\(try piece.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(EditMealItemDTO(quantity: 2, foodMeasureId: nil, mealType: "dinner"))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .notFound)
                    let reason = try res.content.decode(ErrorResponseDTO.self).reason
                    #expect(reason == "Repas introuvable.")
                    
                })
                
                // Un seul repas, celui de Noah, avec sa ligne
                #expect(try await Meal.query(on: app.db).count() == 1)
                #expect(try await MealItem.query(on: app.db).filter(\.$id.$meal.$id == othersLunch.requireID()).count() == 1)
                
            }
        }
        
        @Test("Sans jeton ou avec un jeton expiré : 401 sur le déplacement ; la ligne reste dans son repas")
        func testAccessRequiresValidToken() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let piece = try await addMeasure("piece", grams: 60, to: egg, on: app.db)
                let lunch = try await createMeal(user: user, lines: [(piece, 2)], on: app.db)
                try await createMealType("dinner", on: app.db)
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                let path = "/main/meals/\(try lunch.requireID())/items/\(try piece.requireID())"
                
                for token in [nil, expired] {
                    
                    // Act : agir
                    try await app.testing().test(.PATCH, path, beforeRequest: { req in
                        
                        if let token { req.headers.bearerAuthorization = BearerAuthorization(token: token) }
                        try req.content.encode(EditMealItemDTO(quantity: 2, foodMeasureId: nil, mealType: "dinner"))
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .unauthorized)
                        
                    })
                    
                }
                
                #expect(try await Meal.query(on: app.db).count() == 1)
                
            }
        }
        
    }
}

extension DatabaseTests.ApiMoveMealItemTests {
    
    //MARK: F35(retours d'usage) helpers
    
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
    
    //Créer un repas du 12/12/2026 et ses lignes (le type est créé au besoin)
    private func createMeal(user: User, type name: String = "lunch", lines: [(FoodMeasure, Double)], on db: any Database) async throws -> Meal {
        
        let type = try await MealType.query(on: db).filter(\.$name == name).first() ?? MealType()
        
        if type.id == nil {
            
            type.name = name
            type.mealOrder = ["breakfast", "lunch", "dinner", "snack"].firstIndex(of: name).map { $0 + 1 } ?? 1
            try await type.save(on: db)
            
        }
        
        let meal = Meal()
        meal.$user.id = try user.requireID()
        meal.$mealType.id = try type.requireID()
        meal.date = try GoalDay.day(from: "2026-12-12")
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
    
    //Créer un type de repas seul (repas d'arrivée pas encore créé)
    private func createMealType(_ name: String, on db: any Database) async throws {
        
        let type = MealType()
        type.name = name
        type.mealOrder = ["breakfast", "lunch", "dinner", "snack"].firstIndex(of: name).map { $0 + 1 } ?? 1
        try await type.save(on: db)
        
    }
    
}
