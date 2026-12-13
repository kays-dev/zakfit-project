// Tests de la story api-food-search (F12) : résultats sans accents ni casse, mes aliments d'abord, aliments des autres cachés, recherche trop courte, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F12 · api-food-search : rechercher un aliment", .serialized)
    struct ApiFoodSearchTests {

        @Test("Une recherche d'au moins 2 caractères renvoie, paginés, les aliments dont le nom la contient, sans tenir compte des accents ni de la casse, avec leur mesure type")
        func testSearchIgnoresAccentsAndCase() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let type = try await createType(on: app.db)
                try await createFood("Crème fraîche épaisse", type: type, on: app.db)
                let dessert = try await createFood("Crème dessert, vanille", type: type, on: app.db)
                try await addMeasure("serving", grams: 125, to: dessert, on: app.db)
                try await createFood("Lait entier", type: type, on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                try await app.testing().test(.GET, "/main/foods?q=CREME&per=10", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let page = try res.content.decode(Page<FoodResponseDTO>.self)
                    #expect(page.items.map(\.name) == ["Crème dessert, vanille", "Crème fraîche épaisse"])
                    #expect(page.metadata.total == 2 && page.metadata.per == 10)
                    #expect(page.items.first?.kcal100g == 200 && page.items.first?.source == .ciqual && page.items.first?.isMine == false)
                    // Mesure type : la portion si l'aliment en a une, sinon 100 g
                    #expect(page.items.first?.typicalUnit == "serving" && page.items.first?.typicalGrams == 125)
                    #expect(page.items.last?.typicalUnit == "100_g" && page.items.last?.typicalGrams == 100)
                    // Unités prévues pour l'aliment (choix de la quantité, F14)
                    #expect(page.items.first?.measures.map(\.unit) == ["serving"] && page.items.first?.measures.first?.grams == 125)
                    #expect(page.items.last?.measures.isEmpty == true)

                })

            }
        }

        @Test("Mes aliments personnalisés qui correspondent apparaissent en tête, avant les aliments Ciqual")
        func testMyFoodsComeFirst() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let type = try await createType(on: app.db)
                try await createFood("Pomme, crue", type: type, on: app.db)
                try await createFood("Tarte aux pommes", type: type, on: app.db)
                try await createFood("Velouté pomme maison", type: type, owner: user, on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                try await app.testing().test(.GET, "/main/foods?q=pomme", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    // Assert : vérifier
                    let page = try res.content.decode(Page<FoodResponseDTO>.self)
                    #expect(page.items.map(\.name) == ["Velouté pomme maison", "Pomme, crue", "Tarte aux pommes"])
                    #expect(page.items.first?.isMine == true && page.items.first?.source == .custom)

                })

            }
        }

        @Test("Les aliments personnalisés d'un autre utilisateur n'apparaissent jamais, ni dans la recherche ni dans « Mes aliments »")
        func testOthersFoodsAreHidden() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                let type = try await createType(on: app.db)
                try await createFood("Pomme, crue", type: type, on: app.db)
                try await createFood("Pomme de Noah", type: type, owner: other, on: app.db)
                try await createFood("Ma compote", type: type, owner: user, on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act + Assert
                try await app.testing().test(.GET, "/main/foods?q=pomme", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    let page = try res.content.decode(Page<FoodResponseDTO>.self)
                    #expect(page.items.map(\.name) == ["Pomme, crue"])

                })
                try await app.testing().test(.GET, "/main/foods?mine=true", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    // « Mes aliments » sans recherche : seulement les miens
                    #expect(res.status == .ok)
                    let page = try res.content.decode(Page<FoodResponseDTO>.self)
                    #expect(page.items.map(\.name) == ["Ma compote"])

                })

            }
        }

        @Test("Une recherche de moins de 2 caractères (ou absente) est refusée (400) avec un message clair")
        func testTooShortSearchIsRefused() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let token = try makeToken(for: try user.requireID())

                for path in ["/main/foods?q=p", "/main/foods?q=%20%20", "/main/foods"] {

                    // Act : agir
                    try await app.testing().test(.GET, path, beforeRequest: { req in

                        req.headers.bearerAuthorization = BearerAuthorization(token: token)

                    }, afterResponse: { res in

                        // Assert : vérifier
                        #expect(res.status == .badRequest, "\(path)")
                        let reason = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(reason == "Tape au moins 2 caractères pour chercher un aliment.")

                    })

                }

            }
        }

        @Test("Sans jeton ou avec un jeton expiré : 401")
        func testAccessRequiresValidToken() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))

                // Act + Assert
                try await app.testing().test(.GET, "/main/foods?q=pomme", afterResponse: { res in

                    #expect(res.status == .unauthorized)

                })
                try await app.testing().test(.GET, "/main/foods?q=pomme", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: expired)

                }, afterResponse: { res in

                    #expect(res.status == .unauthorized)

                })

            }
        }

    }
}

extension DatabaseTests.ApiFoodSearchTests {

    //MARK: F12(rechercher un aliment) helpers

    //Créer un compte directement en base
    private func createUser(on db: any Database, email: String = "kayla@zakfit.app") async throws -> User {

        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"))
        try await user.save(on: db)

        return user

    }

    //Créer une famille d'aliments
    private func createType(on db: any Database) async throws -> FoodType {

        let type = FoodType()
        type.name = "dairy"
        try await type.save(on: db)

        return type

    }

    //Créer un aliment : Ciqual sans créateur, personnalisé avec un créateur
    @discardableResult
    private func createFood(_ name: String, type: FoodType, owner: User? = nil, on db: any Database) async throws -> Food {

        let food = Food()
        food.$foodType.id = try type.requireID()
        food.$user.id = try owner?.requireID()
        food.name = name
        food.kcal100g = 200
        food.protein100g = 3
        food.carbs100g = 20
        food.fat100g = 10
        food.source = owner == nil ? .ciqual : .custom
        // Un aliment Ciqual a son code (règle de la base)
        food.ciqualCode = owner == nil ? String(name.unicodeScalars.reduce(0) { ($0 * 31 + Int($1.value)) % 100_000 }) : nil
        try await food.save(on: db)

        return food

    }

    //Ajouter une mesure à un aliment (l'unité est créée au besoin)
    private func addMeasure(_ unitName: String, grams: Double, to food: Food, on db: any Database) async throws {

        let unit = FoodUnit()
        unit.name = unitName
        try await unit.save(on: db)

        let measure = FoodMeasure()
        measure.$food.id = try food.requireID()
        measure.$foodUnit.id = try unit.requireID()
        measure.gramsPerUnit = grams
        try await measure.save(on: db)

    }

}
