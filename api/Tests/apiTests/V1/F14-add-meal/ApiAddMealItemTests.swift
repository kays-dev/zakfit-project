// Tests de la story api-add-meal-item (F14) : ajout réussi et calcul, un repas par type et par jour, saisie invalide, aliment d'un autre, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F14 · api-add-meal-item : ajouter un aliment à un repas", .serialized)
    struct ApiAddMealItemTests {
        
        @Test("Un ajout valide enregistre la ligne et renvoie le repas avec ses lignes et ses totaux (201) : 150 g de pomme à 52 kcal = 78 kcal")
        func testAddItemReturnsMealWithTotals() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                let apple = try await createFood("Pomme, crue", kcal: 52, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: apple, on: app.db)
                let token = try makeToken(for: try user.requireID())
                let body = AddMealItemDTO(mealType: "lunch", day: "2026-12-12", foodMeasureId: try grams.requireID(), quantity: 150)
                
                // Act : agir
                try await app.testing().test(.POST, "/main/meals/items", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(body)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .created, "\(res.body.string)")
                    let meal = try res.content.decode(MealResponseDTO.self)
                    #expect(meal.mealType == "lunch")
                    #expect(meal.items.count == 1)
                    #expect(meal.items.first?.foodName == "Pomme, crue" && meal.items.first?.unit == "g" && meal.items.first?.quantity == 150)
                    #expect(meal.items.first?.nutrients.kcal == 78)
                    #expect(meal.total.kcal == 78 && meal.total.protein == 0.5 && meal.total.carbs == 15 && meal.total.fat == 0.3)
                    
                })
                
                // Le repas appartient à l'utilisateur du jeton, au jour de l'iPhone
                let meal = try #require(try await Meal.query(on: app.db).first())
                #expect(meal.$user.id == (try user.requireID()))
                #expect(meal.date == (try GoalDay.day(from: "2026-12-12")))
                
            }
        }
        
        @Test("Un même type le même jour rejoint le même repas ; la même unité additionne les quantités (jamais au-delà de 99 999,9) ; un autre jour crée un autre repas")
        func testOneMealPerTypeAndDay() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let piece = try await addMeasure("piece", grams: 60, to: egg, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let token = try makeToken(for: try user.requireID())
                let additions = [
                    AddMealItemDTO(mealType: "breakfast", day: "2026-12-12", foodMeasureId: try piece.requireID(), quantity: 1),
                    AddMealItemDTO(mealType: "breakfast", day: "2026-12-12", foodMeasureId: try piece.requireID(), quantity: 1),
                    AddMealItemDTO(mealType: "breakfast", day: "2026-12-12", foodMeasureId: try grams.requireID(), quantity: 30),
                    AddMealItemDTO(mealType: "breakfast", day: "2026-12-13", foodMeasureId: try piece.requireID(), quantity: 1)
                ]
                var responses: [MealResponseDTO] = []
                
                // Act : agir
                for body in additions {
                    
                    try await app.testing().test(.POST, "/main/meals/items", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        try req.content.encode(body)
                        
                    }, afterResponse: { res in
                        
                        #expect(res.status == .created, "\(res.body.string)")
                        responses.append(try res.content.decode(MealResponseDTO.self))
                        
                    })
                    
                }
                
                // Assert : vérifier
                // Le 12 : un seul repas, 2 œufs (quantités additionnées) + 30 g ; 150 g en tout = 201 kcal
                #expect(Set(responses.prefix(3).map(\.id)).count == 1)
                let twelfth = try #require(responses.dropLast().last)
                #expect(twelfth.items.map(\.quantity).sorted() == [2, 30])
                #expect(twelfth.total.kcal == 201)
                // Le 13 : un autre repas
                #expect(responses.last?.id != twelfth.id)
                #expect(try await Meal.query(on: app.db).count() == 2)
                
                // Une addition au-delà de 99 999,9 est refusée (400) : la quantité reste celle d'avant
                try await app.testing().test(.POST, "/main/meals/items", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(AddMealItemDTO(mealType: "breakfast", day: "2026-12-13", foodMeasureId: try piece.requireID(), quantity: 99_999.9))
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .badRequest)
                    
                })
                let thirteenth = try #require(responses.last)
                let item = try await MealItem.query(on: app.db).filter(\.$id.$meal.$id == thirteenth.id).first()
                #expect(item?.quantity == 1)
                
            }
        }
        
        @Test("Une quantité nulle, négative ou au-delà de 99 999,9, un type ou un jour inconnus sont refusés (400) et rien n'est enregistré ; la liste des types de repas est fournie")
        func testInvalidDataIsRefused() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createMealTypes(on: app.db)
                let apple = try await createFood("Pomme, crue", kcal: 52, on: app.db)
                let measureID = try await addMeasure("g", grams: 1, to: apple, on: app.db).requireID()
                let token = try makeToken(for: try user.requireID())
                let invalid = [
                    AddMealItemDTO(mealType: "lunch", day: "2026-12-12", foodMeasureId: measureID, quantity: 0),
                    AddMealItemDTO(mealType: "lunch", day: "2026-12-12", foodMeasureId: measureID, quantity: -1),
                    // Arrondie à une décimale comme la base : 0
                    AddMealItemDTO(mealType: "lunch", day: "2026-12-12", foodMeasureId: measureID, quantity: 0.04),
                    AddMealItemDTO(mealType: "lunch", day: "2026-12-12", foodMeasureId: measureID, quantity: 100_000),
                    AddMealItemDTO(mealType: "brunch", day: "2026-12-12", foodMeasureId: measureID, quantity: 100),
                    AddMealItemDTO(mealType: "lunch", day: "12/12/2026", foodMeasureId: measureID, quantity: 100)
                ]
                
                for body in invalid {
                    
                    // Act : agir
                    try await app.testing().test(.POST, "/main/meals/items", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        try req.content.encode(body)
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .badRequest, "\(body)")
                        let reason = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(reason == "Erreur lors de l'enregistrement des données.")
                        
                    })
                    
                }
                
                #expect(try await Meal.query(on: app.db).count() == 0)
                #expect(try await MealItem.query(on: app.db).count() == 0)
                
                // La liste des types de repas, dans l'ordre de la journée
                try await app.testing().test(.GET, "/main/meal-types", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok)
                    let types = try res.content.decode([MealTypeResponseDTO].self)
                    #expect(types.map(\.name) == ["breakfast", "lunch", "dinner", "snack"])
                    
                })
                
            }
        }
        
        @Test("Une mesure d'un aliment personnalisé d'un autre utilisateur, ou une mesure inconnue, est introuvable (404) et rien n'est enregistré ; mon aliment personnalisé s'ajoute")
        func testOthersFoodIsNotFound() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                try await createMealTypes(on: app.db)
                let othersCake = try await createFood("Gâteau de Noah", kcal: 400, owner: other, on: app.db)
                let othersMeasureID = try await addMeasure("serving", grams: 80, to: othersCake, on: app.db).requireID()
                let token = try makeToken(for: try user.requireID())
                
                for measureID in [othersMeasureID, UUID()] {
                    
                    // Act : agir
                    try await app.testing().test(.POST, "/main/meals/items", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        try req.content.encode(AddMealItemDTO(mealType: "snack", day: "2026-12-12", foodMeasureId: measureID, quantity: 1))
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .notFound)
                        let reason = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(reason == "Aliment introuvable.")
                        
                    })
                    
                }
                
                #expect(try await Meal.query(on: app.db).count() == 0)
                
                // Mon propre aliment personnalisé, lui, s'ajoute (201)
                let mine = try await createFood("Ma compote", kcal: 80, owner: user, on: app.db)
                let mineMeasureID = try await addMeasure("pot", grams: 100, to: mine, on: app.db).requireID()
                
                try await app.testing().test(.POST, "/main/meals/items", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(AddMealItemDTO(mealType: "snack", day: "2026-12-12", foodMeasureId: mineMeasureID, quantity: 1))
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .created, "\(res.body.string)")
                    
                })
                
            }
        }
        
        @Test("Sans jeton ou avec un jeton expiré : 401, sur l'ajout comme sur la liste des types")
        func testAccessRequiresValidToken() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                let body = AddMealItemDTO(mealType: "lunch", day: "2026-12-12", foodMeasureId: UUID(), quantity: 1)
                
                for (method, path) in [(HTTPMethod.POST, "/main/meals/items"), (.GET, "/main/meal-types")] {
                    
                    // Act + Assert
                    try await app.testing().test(method, path, beforeRequest: { req in
                        
                        if method == .POST { try req.content.encode(body) }
                        
                    }, afterResponse: { res in
                        
                        #expect(res.status == .unauthorized, "\(path)")
                        
                    })
                    try await app.testing().test(method, path, beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: expired)
                        if method == .POST { try req.content.encode(body) }
                        
                    }, afterResponse: { res in
                        
                        #expect(res.status == .unauthorized, "\(path)")
                        
                    })
                    
                }
                
                #expect(try await Meal.query(on: app.db).count() == 0)
                
            }
        }
        
    }
}

extension DatabaseTests.ApiAddMealItemTests {
    
    //MARK: F14(ajouter un repas) helpers
    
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
    
    //Créer un aliment (macros de la pomme) : Ciqual sans créateur, personnalisé avec un créateur
    private func createFood(_ name: String, kcal: Double, owner: User? = nil, on db: any Database) async throws -> Food {
        
        let type = try await FoodType.query(on: db).first() ?? FoodType()
        
        if type.id == nil {
            
            type.name = "fruits"
            try await type.save(on: db)
            
        }
        
        let food = Food()
        food.$foodType.id = try type.requireID()
        food.$user.id = try owner?.requireID()
        food.name = name
        food.kcal100g = kcal
        food.protein100g = 0.3
        food.carbs100g = 10
        food.fat100g = 0.2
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
    
}
