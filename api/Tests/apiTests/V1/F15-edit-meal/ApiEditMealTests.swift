// Tests de la story api-edit-meal (F15) : modifier une ligne (quantité, unité, fusion), retirer une ligne, supprimer un repas, saisie invalide, repas d'un autre, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F15 · api-edit-meal : modifier ou supprimer un repas", .serialized)
    struct ApiEditMealTests {
        
        @Test("Changer la quantité met à jour la ligne et les totaux (200) ; une nouvelle unité déplace la ligne ; une unité déjà dans le repas fusionne les lignes ; la fiche de l'aliment donne ses unités")
        func testEditItemUpdatesMeal() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Déjeuner : 2 œufs (60 g pièce) et 30 g d'œuf ; 134 kcal pour 100 g
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let piece = try await addMeasure("piece", grams: 60, to: egg, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let serving = try await addMeasure("serving", grams: 100, to: egg, on: app.db)
                let meal = try await createMeal(user: user, lines: [(piece, 2), (grams, 30)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                let mealID = try meal.requireID()
                
                // Act : agir
                // 3 œufs au lieu de 2 : 180 g + 30 g = 210 g = 281,4 kcal
                try await app.testing().test(.PATCH, "/main/meals/\(mealID)/items/\(try piece.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(EditMealItemDTO(quantity: 3, foodMeasureId: nil))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let updated = try res.content.decode(MealResponseDTO.self)
                    #expect(updated.items.map(\.quantity).sorted() == [3, 30])
                    #expect(updated.total.kcal == 281.4)
                    
                })
                
                // Les 30 g passent en portion (1 portion = 100 g) : la ligne change d'unité
                try await app.testing().test(.PATCH, "/main/meals/\(mealID)/items/\(try grams.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(EditMealItemDTO(quantity: 1, foodMeasureId: try serving.requireID()))
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    let updated = try res.content.decode(MealResponseDTO.self)
                    #expect(Set(updated.items.map(\.unit)) == ["piece", "serving"])
                    #expect(updated.items.first { $0.unit == "serving" }?.quantity == 1)
                    // 3 × 60 g + 100 g = 280 g à 134 kcal pour 100 g
                    #expect(updated.total.kcal == 375.2)
                    
                })
                
                // La portion passe en pièce : déjà dans le repas, les quantités s'additionnent (3 + 2)
                try await app.testing().test(.PATCH, "/main/meals/\(mealID)/items/\(try serving.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(EditMealItemDTO(quantity: 2, foodMeasureId: try piece.requireID()))
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    let updated = try res.content.decode(MealResponseDTO.self)
                    #expect(updated.items.count == 1)
                    #expect(updated.items.first?.unit == "piece" && updated.items.first?.quantity == 5)
                    
                })
                
                #expect(try await MealItem.query(on: app.db).count() == 1)
                
                // La fiche de l'aliment donne ses 3 unités (changer l'unité dans l'app)
                try await app.testing().test(.GET, "/main/foods/\(try egg.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    let food = try res.content.decode(FoodResponseDTO.self)
                    #expect(food.name == "Œuf, entier, cuit dur")
                    #expect(Set(food.measures.map(\.unit)) == ["piece", "g", "serving"])
                    
                })
                
            }
        }
        
        @Test("Retirer une ligne renvoie le repas (200) ; retirer la dernière supprime le repas (204) ; supprimer un repas efface ses lignes (204)")
        func testRemoveItemAndDeleteMeal() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Déjeuner : 2 œufs et 30 g ; dîner : 1 œuf
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let piece = try await addMeasure("piece", grams: 60, to: egg, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let lunch = try await createMeal(user: user, lines: [(piece, 2), (grams, 30)], on: app.db)
                let dinner = try await createMeal(user: user, type: "dinner", lines: [(piece, 1)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                let lunchID = try lunch.requireID()
                
                // Act : agir
                try await app.testing().test(.DELETE, "/main/meals/\(lunchID)/items/\(try grams.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let updated = try res.content.decode(MealResponseDTO.self)
                    #expect(updated.items.map(\.unit) == ["piece"])
                    #expect(updated.total.kcal == 160.8)
                    
                })
                
                // La dernière ligne : le repas vide est supprimé
                try await app.testing().test(.DELETE, "/main/meals/\(lunchID)/items/\(try piece.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .noContent)
                    
                })
                
                #expect(try await Meal.find(lunchID, on: app.db) == nil)
                
                // Supprimer le dîner : le repas et sa ligne disparaissent
                try await app.testing().test(.DELETE, "/main/meals/\(try dinner.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .noContent)
                    
                })
                
                #expect(try await Meal.query(on: app.db).count() == 0)
                #expect(try await MealItem.query(on: app.db).count() == 0)
                
            }
        }
        
        @Test("Une quantité nulle, négative ou trop grande est refusée (400) ; l'unité d'un autre aliment ou inconnue est introuvable (404) ; une fusion au-delà de 99 999,9 est refusée ; rien ne change")
        func testInvalidEditIsRefused() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let apple = try await createFood("Pomme, crue", kcal: 52, on: app.db)
                let piece = try await addMeasure("piece", grams: 60, to: egg, on: app.db)
                let grams = try await addMeasure("g", grams: 1, to: egg, on: app.db)
                let appleGrams = try await addMeasure("g", grams: 1, to: apple, on: app.db)
                let meal = try await createMeal(user: user, lines: [(piece, 2), (grams, 99_999.9)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                let path = "/main/meals/\(try meal.requireID())/items/\(try piece.requireID())"
                let refused: [(EditMealItemDTO, HTTPResponseStatus, String)] = [
                    (EditMealItemDTO(quantity: 0, foodMeasureId: nil), .badRequest, "Erreur lors de l'enregistrement des données."),
                    (EditMealItemDTO(quantity: -1, foodMeasureId: nil), .badRequest, "Erreur lors de l'enregistrement des données."),
                    // Arrondie à une décimale comme la base : 0
                    (EditMealItemDTO(quantity: 0.04, foodMeasureId: nil), .badRequest, "Erreur lors de l'enregistrement des données."),
                    (EditMealItemDTO(quantity: 100_000, foodMeasureId: nil), .badRequest, "Erreur lors de l'enregistrement des données."),
                    (EditMealItemDTO(quantity: 1, foodMeasureId: try appleGrams.requireID()), .notFound, "Aliment introuvable."),
                    (EditMealItemDTO(quantity: 1, foodMeasureId: UUID()), .notFound, "Aliment introuvable."),
                    // 99 999,9 g + 1 g : au-delà de la limite
                    (EditMealItemDTO(quantity: 1, foodMeasureId: try grams.requireID()), .badRequest, "Erreur lors de l'enregistrement des données.")
                ]
                
                for (body, status, reason) in refused {
                    
                    // Act : agir
                    try await app.testing().test(.PATCH, path, beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        try req.content.encode(body)
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == status, "\(body)")
                        let message = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(message == reason)
                        
                    })
                    
                }
                
                // Les deux lignes sont intactes
                let items = try await MealItem.query(on: app.db).all()
                #expect(items.map(\.quantity).sorted() == [2, 99_999.9])
                
                // Une ligne absente du repas est introuvable
                try await app.testing().test(.DELETE, "/main/meals/\(try meal.requireID())/items/\(try appleGrams.requireID())", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .notFound)
                    
                })
                
            }
        }
        
        @Test("Le repas d'un autre utilisateur est introuvable (404) en modification comme en suppression, et reste intact ; son aliment personnalisé aussi")
        func testOthersMealIsNotFound() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                let cake = try await createFood("Gâteau de Noah", kcal: 400, owner: other, on: app.db)
                let serving = try await addMeasure("serving", grams: 80, to: cake, on: app.db)
                let othersMeal = try await createMeal(user: other, lines: [(serving, 1)], on: app.db)
                let token = try makeToken(for: try user.requireID())
                let mealPath = "/main/meals/\(try othersMeal.requireID())"
                let itemPath = "\(mealPath)/items/\(try serving.requireID())"
                let requests: [(HTTPMethod, String, String)] = [
                    (.PATCH, itemPath, "Repas introuvable."),
                    (.DELETE, itemPath, "Repas introuvable."),
                    (.DELETE, mealPath, "Repas introuvable."),
                    (.DELETE, "/main/meals/\(UUID())", "Repas introuvable."),
                    (.GET, "/main/foods/\(try cake.requireID())", "Aliment introuvable.")
                ]
                
                for (method, path, reason) in requests {
                    
                    // Act : agir
                    try await app.testing().test(method, path, beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        if method == .PATCH { try req.content.encode(EditMealItemDTO(quantity: 5, foodMeasureId: nil)) }
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .notFound, "\(method) \(path)")
                        let message = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(message == reason)
                        
                    })
                    
                }
                
                // Le repas de Noah est intact
                let item = try #require(try await MealItem.query(on: app.db).first())
                #expect(item.quantity == 1)
                #expect(try await Meal.query(on: app.db).count() == 1)
                
            }
        }
        
        @Test("Sans jeton ou avec un jeton expiré : 401 sur la modification, le retrait, la suppression et la fiche de l'aliment ; rien ne change")
        func testAccessRequiresValidToken() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let egg = try await createFood("Œuf, entier, cuit dur", kcal: 134, on: app.db)
                let piece = try await addMeasure("piece", grams: 60, to: egg, on: app.db)
                let meal = try await createMeal(user: user, lines: [(piece, 2)], on: app.db)
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                let mealPath = "/main/meals/\(try meal.requireID())"
                let itemPath = "\(mealPath)/items/\(try piece.requireID())"
                let requests: [(HTTPMethod, String)] = [(.PATCH, itemPath), (.DELETE, itemPath), (.DELETE, mealPath), (.GET, "/main/foods/\(try egg.requireID())")]
                
                for (method, path) in requests {
                    
                    for token in [nil, expired] {
                        
                        // Act : agir
                        try await app.testing().test(method, path, beforeRequest: { req in
                            
                            if let token { req.headers.bearerAuthorization = BearerAuthorization(token: token) }
                            if method == .PATCH { try req.content.encode(EditMealItemDTO(quantity: 5, foodMeasureId: nil)) }
                            
                        }, afterResponse: { res in
                            
                            // Assert : vérifier
                            #expect(res.status == .unauthorized, "\(method) \(path)")
                            
                        })
                        
                    }
                    
                }
                
                let item = try #require(try await MealItem.query(on: app.db).first())
                #expect(item.quantity == 2)
                
            }
        }
        
    }
}

extension DatabaseTests.ApiEditMealTests {
    
    //MARK: F15(modifier un repas) helpers
    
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
    
}
