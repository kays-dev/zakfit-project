// Tests de la story api-jwt-auth (F02) : jeton valide, sans jeton, jeton expiré ou falsifié, clé de signature vide.

@testable import api
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F02 · api-jwt-auth : seules les requêtes munies d'un jeton valide passent", .serialized)
    struct ApiJwtAuthTests {

        @Test("Un jeton valide donne accès à la route protégée et l'utilisateur du jeton est reconnu")
        func testValidTokenReturnsTokenUser() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Une route protégée de test et un jeton valide
                registerProtectedRoute(on: app)
                let userID = UUID()
                let token = try makeToken(for: userID)

                // Act : agir
                // Appeler la route avec le jeton
                try await app.testing().test(.GET, "/iosapp/test-me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    // Assert : vérifier
                    // 200 et l'identifiant de l'utilisateur du jeton
                    #expect(res.status == .ok, "\(res.body.string)")
                    #expect(res.body.string == userID.uuidString)

                })
            }
        }

        @Test("Sans jeton, la route protégée répond 401 et ne renvoie aucune donnée")
        func testMissingTokenReturnsUnauthorized() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Une route protégée de test
                registerProtectedRoute(on: app)

                // Act : agir
                // Appeler la route sans en-tête Authorization
                try await app.testing().test(.GET, "/iosapp/test-me", afterResponse: { res in

                    // Assert : vérifier
                    // 401 et seulement le message d'erreur
                    #expect(res.status == .unauthorized)
                    let body = try res.content.decode(ErrorResponseDTO.self)
                    #expect(body.error)
                    #expect(body.reason == AccessError.failedAuth.reason)

                })
            }
        }

        @Test("Un jeton expiré répond 401")
        func testExpiredTokenReturnsUnauthorized() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Un jeton expiré depuis une minute
                registerProtectedRoute(on: app)
                let token = try makeToken(for: UUID(), expiration: Date().addingTimeInterval(-60))

                // Act : agir
                // Appeler la route avec le jeton expiré
                try await app.testing().test(.GET, "/iosapp/test-me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    // Assert : vérifier
                    // 401
                    #expect(res.status == .unauthorized)
                    let body = try res.content.decode(ErrorResponseDTO.self)
                    #expect(body.reason == AccessError.failedAuth.reason)

                })
            }
        }

        @Test("Un jeton signé avec une autre clé répond 401")
        func testForgedTokenReturnsUnauthorized() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Un jeton valide en apparence, mais signé avec une autre clé
                registerProtectedRoute(on: app)
                let token = try makeToken(for: UUID(), key: "cle-qui-n-est-pas-celle-de-l-api")

                // Act : agir
                // Appeler la route avec le jeton falsifié
                try await app.testing().test(.GET, "/iosapp/test-me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    // Assert : vérifier
                    // 401
                    #expect(res.status == .unauthorized)
                    let body = try res.content.decode(ErrorResponseDTO.self)
                    #expect(body.reason == AccessError.failedAuth.reason)

                })
            }
        }

        @Test("Une clé de signature vide arrête l'API au démarrage, sans quoi les jetons seraient faciles à falsifier")
        func testEmptyJwtSecretStopsTheApi() throws {

            // Arrange : préparer
            // Tous les réglages, avec JWT_SECRET déclaré mais vide
            let values = ["DATABASE_HOST": "127.0.0.1", "DATABASE_USERNAME": "root", "DATABASE_PASSWORD": "", "DATABASE_TEST_NAME": "zakfit_test", "JWT_SECRET": ""]

            // Act : agir
            // Charger les réglages
            let error = try #require(throws: SettingsError.self) {

                try Settings.load(for: .testing, read: { values[$0] })

            }

            // Assert : vérifier
            // L'erreur nomme la clé vide
            #expect(error == .empty("JWT_SECRET"))

        }

    }
}

extension DatabaseTests.ApiJwtAuthTests {

    //MARK: F02(protéger les routes par un jeton) helpers

    //Ajouter une route protégée de test : elle renvoie l'identifiant de l'utilisateur du jeton
    private func registerProtectedRoute(on app: Application) {

        app.grouped("iosapp").grouped(JWTMiddleware()).get("test-me") { req async throws -> String in

            let payload = try req.auth.require(UserPayload.self)

            return payload.id.uuidString

        }

    }

}
