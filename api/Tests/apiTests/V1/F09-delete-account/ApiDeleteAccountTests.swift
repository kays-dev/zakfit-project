// Tests de la story api-delete-account (F09) : compte et données supprimés, connexion impossible, jeton refusé ensuite, autres comptes intacts, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F09 · api-delete-account : supprimer son compte", .serialized)
    struct ApiDeleteAccountTests {

        @Test("La suppression efface le compte et toutes ses données (repas avec un aliment personnalisé, activités, objectifs, pesées, aliments) : 204")
        func testDeleteRemovesAccountAndData() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Un compte avec un repas qui utilise son propre aliment personnalisé
                let user = try await createUser(on: app.db)
                try await createData(for: user, on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                try await app.testing().test(.DELETE, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .noContent, "\(res.body.string)")

                })

                // Assert : vérifier
                // Plus rien pour ce compte
                let users = try await User.query(on: app.db).count()
                let meals = try await Meal.query(on: app.db).count()
                let items = try await MealItem.query(on: app.db).count()
                let foods = try await Food.query(on: app.db).count()
                let activities = try await Activity.query(on: app.db).count()
                let goals = try await Goal.query(on: app.db).count()
                let weighIns = try await WeighIn.query(on: app.db).count()
                let remaining: [Int] = [users, meals, items, foods, activities, goals, weighIns]
                #expect(remaining.allSatisfy { $0 == 0 }, "\(remaining)")

            }
        }

        @Test("Après la suppression, l'e-mail et le mot de passe ne connectent plus, et l'ancien jeton est refusé (401)")
        func testDeletedAccountCannotLogIn() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let token = try makeToken(for: try user.requireID())
                try await app.testing().test(.DELETE, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    #expect(res.status == .noContent)

                })

                // Act + Assert
                try await app.testing().test(.POST, "/main/auth/login", beforeRequest: { req in

                    try req.content.encode(LoginDTO(email: "kayla@zakfit.app", password: "MotDePasse2026"), as: .json)

                }, afterResponse: { res in

                    #expect(res.status == .unauthorized)

                })
                try await app.testing().test(.GET, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    #expect(res.status == .unauthorized)

                })

            }
        }

        @Test("Les comptes des autres utilisateurs et leurs données ne bougent pas")
        func testOtherAccountsAreUntouched() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                try await createData(for: other, on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                try await app.testing().test(.DELETE, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    #expect(res.status == .noContent)

                })

                // Assert : vérifier
                // Noah et toutes ses données sont là
                let users = try await User.query(on: app.db).all()
                #expect(users.map(\.email) == ["noah@zakfit.app"])
                let meals = try await Meal.query(on: app.db).count()
                let activities = try await Activity.query(on: app.db).count()
                let foods = try await Food.query(on: app.db).count()
                #expect(meals == 1 && activities == 1 && foods == 1)

            }
        }

        @Test("Sans jeton ou avec un jeton expiré : 401, rien n'est supprimé")
        func testAccessRequiresValidToken() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))

                // Act + Assert
                try await app.testing().test(.DELETE, "/main/me", afterResponse: { res in

                    #expect(res.status == .unauthorized)

                })
                try await app.testing().test(.DELETE, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: expired)

                }, afterResponse: { res in

                    #expect(res.status == .unauthorized)

                })

                // Assert : vérifier
                let count = try await User.query(on: app.db).count()
                #expect(count == 1)

            }
        }

        @Test("L'e-mail d'un compte supprimé peut servir à une nouvelle inscription")
        func testEmailIsFreeAfterDeletion() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let token = try makeToken(for: try user.requireID())
                try await app.testing().test(.DELETE, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    #expect(res.status == .noContent)

                })

                // Act : agir
                try await app.testing().test(.POST, "/main/auth/register", beforeRequest: { req in

                    try req.content.encode(RegisterDTO(firstName: "Kayla", lastName: "Stanford", email: "kayla@zakfit.app", password: "MotDePasse2026", birthDate: Calendar(identifier: .gregorian).date(byAdding: .year, value: -30, to: Date())!, heightCm: 168, weightKg: 70, activityLevel: .moderate, dietaryRestriction: .noRestriction, healthGoal: .lose, targetWeightKg: nil), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .created, "\(res.body.string)")

                })

            }
        }

    }
}

extension DatabaseTests.ApiDeleteAccountTests {

    //MARK: F09(supprimer son compte) helpers

    //Créer un compte directement en base
    private func createUser(on db: any Database, email: String = "kayla@zakfit.app") async throws -> User {

        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"))
        try await user.save(on: db)

        return user

    }

    //Créer les données d'un compte : aliment personnalisé et sa mesure, repas qui l'utilise, activité, objectif, pesée
    private func createData(for user: User, on db: any Database) async throws {

        let userID = try user.requireID()

        let foodType = FoodType()
        foodType.name = "type-\(userID.uuidString.prefix(8))"
        try await foodType.save(on: db)
        let unit = FoodUnit()
        unit.name = "unit-\(userID.uuidString.prefix(8))"
        try await unit.save(on: db)
        let mealType = MealType()
        mealType.name = "meal-\(userID.uuidString.prefix(8))"
        mealType.mealOrder = 1
        try await mealType.save(on: db)
        let activityType = ActivityType()
        activityType.name = "sport-\(userID.uuidString.prefix(8))"
        try await activityType.save(on: db)

        let food = Food()
        food.$foodType.id = try foodType.requireID()
        food.$user.id = userID
        food.name = "Gâteau maison"
        food.kcal100g = 400
        food.protein100g = 5
        food.carbs100g = 50
        food.fat100g = 20
        food.source = .custom
        try await food.save(on: db)

        let measure = FoodMeasure()
        measure.$food.id = try food.requireID()
        measure.$foodUnit.id = try unit.requireID()
        measure.gramsPerUnit = 100
        try await measure.save(on: db)

        let meal = Meal()
        meal.$user.id = userID
        meal.$mealType.id = try mealType.requireID()
        meal.date = Date()
        try await meal.save(on: db)

        let item = MealItem()
        item.$id.$meal.id = try meal.requireID()
        item.$id.$foodMeasure.id = try measure.requireID()
        item.quantity = 1
        try await item.create(on: db)

        let activity = Activity()
        activity.$user.id = userID
        activity.$activityType.id = try activityType.requireID()
        activity.performedAt = Date()
        activity.durationMin = 30
        try await activity.save(on: db)

        let goal = Goal()
        goal.$user.id = userID
        goal.startDate = Date()
        goal.calorieMode = .manual
        goal.dailyCalories = 2000
        try await goal.save(on: db)

        let weighIn = WeighIn()
        weighIn.$user.id = userID
        weighIn.weightKg = 70
        weighIn.weighedAt = Date()
        try await weighIn.save(on: db)

    }

}
