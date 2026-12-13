// Tests de la story api-custom-food (F13) : aliment créé à mon nom, listes fournies, nom déjà utilisé, valeurs incohérentes, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F13 · api-custom-food : créer un aliment personnalisé", .serialized)
    struct ApiCustomFoodTests {
        
        @Test("Un aliment valide est créé à mon nom avec « g », « 100 g » et les unités choisies (201), au format de la recherche")
        func testCreateFoodWithMeasures() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createLists(on: app.db)
                let token = try makeToken(for: try user.requireID())
                let body = CreateFoodDTO(name: "  Muesli matin  ", foodType: "breakfast_cereals", kcal100g: 380, protein100g: 10, carbs100g: 60, fat100g: 8, measures: [CreateFoodMeasureDTO(unit: "serving", grams: 60)])
                
                // Act : agir
                try await app.testing().test(.POST, "/main/foods", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(body)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .created, "\(res.body.string)")
                    let food = try res.content.decode(FoodResponseDTO.self)
                    #expect(food.name == "Muesli matin" && food.foodType == "breakfast_cereals")
                    #expect(food.source == .custom && food.isMine)
                    #expect(food.kcal100g == 380 && food.protein100g == 10 && food.carbs100g == 60 && food.fat100g == 8)
                    #expect(Set(food.measures.map(\.unit)) == ["g", "100_g", "serving"])
                    #expect(food.measures.first { $0.unit == "serving" }?.grams == 60)
                    #expect(food.typicalUnit == "serving" && food.typicalGrams == 60)
                    
                })
                
                // L'aliment est relié à l'utilisateur du jeton
                let saved = try #require(try await Food.query(on: app.db).first())
                #expect(saved.$user.id == (try user.requireID()))
                
            }
        }
        
        @Test("Les listes des familles et des unités sont fournies, triées par nom")
        func testListsAreProvided() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createLists(on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                for (path, expected) in [("/main/food-types", ["breakfast_cereals", "eggs", "fruits"]), ("/main/food-units", ["100_g", "g", "piece", "serving"])] {
                    
                    // Act : agir
                    try await app.testing().test(.GET, path, beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .ok, "\(path)")
                        let items = try res.content.decode([FoodListItemResponseDTO].self)
                        #expect(items.map(\.name) == expected, "\(path)")
                        
                    })
                    
                }
                
            }
        }
        
        @Test("Un nom déjà utilisé par un de mes aliments est refusé (409) et rien n'est créé ; un autre utilisateur peut reprendre ce nom")
        func testTakenNameIsRefused() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                try await createLists(on: app.db)
                let token = try makeToken(for: try user.requireID())
                let otherToken = try makeToken(for: try other.requireID())
                let body = CreateFoodDTO(name: "Ma compote", foodType: "fruits", kcal100g: 80, protein100g: 0.5, carbs100g: 18, fat100g: 0.2, measures: nil)
                
                // Act : agir
                var statuses: [HTTPStatus] = []
                
                for bearer in [token, token, otherToken] {
                    
                    try await app.testing().test(.POST, "/main/foods", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: bearer)
                        try req.content.encode(body)
                        
                    }, afterResponse: { res in
                        
                        statuses.append(res.status)
                        
                        if res.status == .conflict {
                            
                            let reason = try res.content.decode(ErrorResponseDTO.self).reason
                            #expect(reason == "Tu as déjà un aliment avec ce nom.")
                            
                        }
                        
                    })
                    
                }
                
                // Assert : vérifier
                // Le 2ᵉ envoi est refusé ; Noah crée le sien
                #expect(statuses == [.created, .conflict, .created])
                #expect(try await Food.query(on: app.db).count() == 2)
                #expect(try await FoodMeasure.query(on: app.db).count() == 4)
                
            }
        }
        
        @Test("Des valeurs incohérentes sont refusées (400) avec un message qui nomme le champ, et rien n'est créé")
        func testInvalidValuesAreRefused() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createLists(on: app.db)
                let token = try makeToken(for: try user.requireID())
                let serving = CreateFoodMeasureDTO(unit: "serving", grams: 60)
                let cases: [(CreateFoodDTO, String)] = [
                    (food(protein: 50, carbs: 40, fat: 20), "Protéines, glucides et lipides : 100 g au total au maximum"),
                    // Arrondis comme la base : 50 + 50 + 0,1 = 100,1
                    (food(protein: 49.96, carbs: 49.96, fat: 0.08), "Protéines, glucides et lipides : 100 g au total au maximum"),
                    (food(kcal: 950), "Énergie entre 0 et 900 kcal pour 100 g"),
                    (food(protein: -1), "Protéines entre 0 et 100 g pour 100 g"),
                    (food(name: String(repeating: "a", count: 151)), "Nom obligatoire (150 caractères au maximum)"),
                    // 31 emojis « famille » : 31 caractères pour Swift, 155 pour la base
                    (food(name: String(repeating: "👨‍👩‍👧", count: 31)), "Nom obligatoire (150 caractères au maximum)"),
                    (food(foodType: "spaceship"), "Famille à choisir dans la liste"),
                    (food(measures: [CreateFoodMeasureDTO(unit: "wheelbarrow", grams: 10)]), "Unités à choisir dans la liste, une fois chacune (hors g et 100 g), avec un poids supérieur à 0"),
                    (food(measures: [CreateFoodMeasureDTO(unit: "g", grams: 1)]), "Unités à choisir dans la liste, une fois chacune (hors g et 100 g), avec un poids supérieur à 0"),
                    (food(measures: [serving, serving]), "Unités à choisir dans la liste, une fois chacune (hors g et 100 g), avec un poids supérieur à 0"),
                    (food(measures: [CreateFoodMeasureDTO(unit: "piece", grams: 0)]), "Unités à choisir dans la liste, une fois chacune (hors g et 100 g), avec un poids supérieur à 0"),
                    // 0,04 g s'arrondit à 0
                    (food(measures: [CreateFoodMeasureDTO(unit: "piece", grams: 0.04)]), "Unités à choisir dans la liste, une fois chacune (hors g et 100 g), avec un poids supérieur à 0")
                ]
                
                for (body, message) in cases {
                    
                    // Act : agir
                    try await app.testing().test(.POST, "/main/foods", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        try req.content.encode(body)
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .badRequest, "\(message)")
                        let reason = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(reason == message)
                        
                    })
                    
                }
                
                #expect(try await Food.query(on: app.db).count() == 0)
                
            }
        }
        
        @Test("Sans jeton ou avec un jeton expiré : 401 ; un identifiant d'utilisateur glissé dans le corps est ignoré")
        func testAccessUsesTokenUser() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                try await createLists(on: app.db)
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                let token = try makeToken(for: try user.requireID())
                
                // Act + Assert
                for (method, path) in [(HTTPMethod.POST, "/main/foods"), (.GET, "/main/food-types"), (.GET, "/main/food-units")] {
                    
                    try await app.testing().test(method, path, beforeRequest: { req in
                        
                        if method == .POST { try req.content.encode(food()) }
                        
                    }, afterResponse: { res in
                        
                        #expect(res.status == .unauthorized, "\(path)")
                        
                    })
                    try await app.testing().test(method, path, beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: expired)
                        if method == .POST { try req.content.encode(food()) }
                        
                    }, afterResponse: { res in
                        
                        #expect(res.status == .unauthorized, "\(path)")
                        
                    })
                    
                }
                
                // Un « userId » de Noah dans le corps : l'aliment est quand même créé au nom du jeton (Kayla)
                try await app.testing().test(.POST, "/main/foods", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    req.headers.contentType = .json
                    req.body = ByteBuffer(string: #"{"userId":"\#(try other.requireID())","name":"Mon pain","foodType":"fruits","kcal100g":250,"protein100g":8,"carbs100g":50,"fat100g":1}"#)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .created, "\(res.body.string)")
                    
                })
                
                let saved = try #require(try await Food.query(on: app.db).first())
                #expect(saved.$user.id == (try user.requireID()))
                
            }
        }
        
    }
}

extension DatabaseTests.ApiCustomFoodTests {
    
    //MARK: F13(créer un aliment personnalisé) helpers
    
    //Créer un compte directement en base
    private func createUser(on db: any Database, email: String = "kayla@zakfit.app") async throws -> User {
        
        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"))
        try await user.save(on: db)
        
        return user
        
    }
    
    //Créer les listes fixes utiles : quelques familles et unités (remplies par le seed en démo)
    private func createLists(on db: any Database) async throws {
        
        for name in ["fruits", "eggs", "breakfast_cereals"] {
            
            let type = FoodType()
            type.name = name
            try await type.save(on: db)
            
        }
        
        for name in ["g", "100_g", "serving", "piece"] {
            
            let unit = FoodUnit()
            unit.name = name
            try await unit.save(on: db)
            
        }
        
    }
    
    //Corps de création valide par défaut, à modifier champ par champ
    private func food(name: String = "Ma tarte", foodType: String = "fruits", kcal: Double = 250, protein: Double = 3, carbs: Double = 30, fat: Double = 12, measures: [CreateFoodMeasureDTO]? = nil) -> CreateFoodDTO {
        
        CreateFoodDTO(name: name, foodType: foodType, kcal100g: kcal, protein100g: protein, carbs100g: carbs, fat100g: fat, measures: measures)
        
    }
    
}
