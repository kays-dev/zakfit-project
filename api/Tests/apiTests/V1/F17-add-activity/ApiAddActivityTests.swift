// Tests de la story api-add-activity (F17) : séance enregistrée, calories facultatives, saisie invalide, accès, utilisateur imposé par le jeton.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F17 · api-add-activity : enregistrer une séance", .serialized)
    struct ApiAddActivityTests {

        @Test("La liste des types est fournie, et une séance valide est créée (201) au nom de l'utilisateur")
        func testCreateActivity() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let running = try await createType("running", on: app.db)
                _ = try await createType("cycling", on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                // Lire les types, puis enregistrer 45 min de course il y a une heure, 410 kcal
                try await app.testing().test(.GET, "/main/activity-types", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .ok)
                    let types = try res.content.decode([ActivityTypeResponseDTO].self)
                    #expect(types.map(\.name) == ["cycling", "running"])

                })
                try await app.testing().test(.POST, "/main/activities", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(CreateActivityDTO(activityTypeId: try running.requireID(), performedAt: Date().addingTimeInterval(-3600), durationMin: 45, burnedCalories: 410), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .created, "\(res.body.string)")
                    let activity = try res.content.decode(ActivityResponseDTO.self)
                    #expect(activity.activityType.name == "running" && activity.durationMin == 45 && activity.burnedCalories == 410)

                })

                // Assert : vérifier
                let saved = try #require(try await Activity.query(on: app.db).first())
                #expect(saved.$user.id == user.id && saved.durationMin == 45)

            }
        }

        @Test("Des calories vides donnent une séance sans calories ; 0 et 5000 kcal, 1 et 1440 min sont acceptées")
        func testCaloriesAreOptional() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let type = try await createType("yoga", on: app.db)
                let token = try makeToken(for: try user.requireID())

                for (calories, duration) in [(nil, 30), (0, 1), (5000, 1440)] as [(Int?, Int)] {

                    // Act : agir
                    try await app.testing().test(.POST, "/main/activities", beforeRequest: { req in

                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        try req.content.encode(CreateActivityDTO(activityTypeId: try type.requireID(), performedAt: Date(), durationMin: duration, burnedCalories: calories), as: .json)

                    }, afterResponse: { res in

                        // Assert : vérifier
                        #expect(res.status == .created, "\(String(describing: calories))")
                        let activity = try res.content.decode(ActivityResponseDTO.self)
                        #expect(activity.burnedCalories == calories)

                    })

                }

                // Assert : vérifier
                let withoutCalories = try await Activity.query(on: app.db).filter(\.$burnedCalories == nil).count()
                #expect(withoutCalories == 1)

            }
        }

        @Test("Une durée nulle ou hors bornes, des calories hors bornes, une date future, un type inconnu ou un corps mal formé : 400 « Erreur lors de l'enregistrement des données », rien n'est enregistré")
        func testInvalidActivityReturnsBadRequest() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let type = try await createType("running", on: app.db)
                let typeID = try type.requireID()
                let token = try makeToken(for: try user.requireID())
                let bodies: [CreateActivityDTO] = [
                    CreateActivityDTO(activityTypeId: typeID, performedAt: Date(), durationMin: 0),
                    CreateActivityDTO(activityTypeId: typeID, performedAt: Date(), durationMin: 1441),
                    CreateActivityDTO(activityTypeId: typeID, performedAt: Date(), durationMin: 30, burnedCalories: 5001),
                    CreateActivityDTO(activityTypeId: typeID, performedAt: Date(), durationMin: 30, burnedCalories: -1),
                    CreateActivityDTO(activityTypeId: typeID, performedAt: Date().addingTimeInterval(86_400), durationMin: 30),
                    CreateActivityDTO(activityTypeId: UUID(), performedAt: Date(), durationMin: 30)
                ]

                for body in bodies {

                    // Act : agir
                    try await app.testing().test(.POST, "/main/activities", beforeRequest: { req in

                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        try req.content.encode(body, as: .json)

                    }, afterResponse: { res in

                        // Assert : vérifier
                        #expect(res.status == .badRequest)
                        let reason = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(reason == "Erreur lors de l'enregistrement des données.")

                    })

                }

                // Act : agir
                // Corps mal formé (durée en texte)
                try await app.testing().test(.POST, "/main/activities", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    req.headers.contentType = .json
                    req.body = ByteBuffer(string: #"{"activityTypeId":"\#(typeID)","performedAt":"2026-12-01T10:00:00Z","durationMin":"trente"}"#)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .badRequest)
                    let reason = try res.content.decode(ErrorResponseDTO.self).reason
                    #expect(reason == "Erreur lors de l'enregistrement des données.")

                })

                // Assert : vérifier
                let count = try await Activity.query(on: app.db).count()
                #expect(count == 0)

            }
        }

        @Test("Sans jeton ou avec un jeton expiré : 401 pour les types comme pour l'enregistrement")
        func testAccessRequiresValidToken() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let type = try await createType("running", on: app.db)
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                let body = CreateActivityDTO(activityTypeId: try type.requireID(), performedAt: Date(), durationMin: 30)

                for (method, path) in [(HTTPMethod.GET, "/main/activity-types"), (.POST, "/main/activities")] {

                    // Act + Assert
                    try await app.testing().test(method, path, beforeRequest: { req in

                        try req.content.encode(body, as: .json)

                    }, afterResponse: { res in

                        #expect(res.status == .unauthorized)

                    })
                    try await app.testing().test(method, path, beforeRequest: { req in

                        req.headers.bearerAuthorization = BearerAuthorization(token: expired)
                        try req.content.encode(body, as: .json)

                    }, afterResponse: { res in

                        #expect(res.status == .unauthorized)

                    })

                }

                // Assert : vérifier
                let count = try await Activity.query(on: app.db).count()
                #expect(count == 0)

            }
        }

        @Test("Un identifiant d'utilisateur glissé dans la demande est ignoré : la séance est créée au nom du jeton")
        func testUserIdInBodyIsIgnored() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                let type = try await createType("running", on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                // Le corps vise le compte de Noah
                try await app.testing().test(.POST, "/main/activities", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    req.headers.contentType = .json
                    req.body = ByteBuffer(string: #"{"userId":"\#(try other.requireID())","activityTypeId":"\#(try type.requireID())","performedAt":"2026-12-01T10:00:00Z","durationMin":30}"#)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .created, "\(res.body.string)")

                })

                // Assert : vérifier
                // Séance de Kayla, aucune pour Noah
                let saved = try #require(try await Activity.query(on: app.db).first())
                #expect(saved.$user.id == user.id)
                let otherCount = try await Activity.query(on: app.db).filter(\.$user.$id == other.requireID()).count()
                #expect(otherCount == 0)

            }
        }

    }
}

extension DatabaseTests.ApiAddActivityTests {

    //MARK: F17(ajouter une activité) helpers

    //Créer un compte directement en base
    private func createUser(on db: any Database, email: String = "kayla@zakfit.app") async throws -> User {

        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"))
        try await user.save(on: db)

        return user

    }

    //Créer un type d'activité directement en base
    private func createType(_ name: String, on db: any Database) async throws -> ActivityType {

        let type = ActivityType()
        type.name = name
        type.met = 5
        try await type.save(on: db)

        return type

    }

}
