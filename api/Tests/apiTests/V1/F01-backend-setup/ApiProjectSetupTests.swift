@testable import api
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F01 · api-project-setup : l'API démarre reliée à la base", .serialized)
    struct ApiProjectSetupTests {

        @Test("GET /health répond 200 quand la base est joignable, et la documentation est consultable")
        func healthAnswers() async throws {
            try await withTestApp { app in
                // Act : appeler la route de santé
                try await app.testing().test(.GET, "/health") { res async throws in
                    // Assert : 200 et statut « ok »
                    #expect(res.status == .ok, "\(res.body.string)")
                    #expect(try res.content.decode(HealthResponseDTO.self).status == "ok")
                }
                // Assert : le fichier lu par Swagger UI est servi
                try await app.testing().test(.GET, "/openapi.yaml") { res async in
                    #expect(res.status == .ok)
                    #expect(res.body.string.contains("openapi: 3"))
                }
            }
        }

        @Test("Une route inconnue répond 404 avec le format d'erreur de l'API")
        func unknownRouteIsNotFound() async throws {
            try await withTestApp { app in
                // Act : appeler une route qui n'existe pas
                try await app.testing().test(.GET, "/nope") { res async throws in
                    // Assert : 404 et corps d'erreur standard
                    #expect(res.status == .notFound)
                    #expect(try res.content.decode(ErrorResponseDTO.self).reason == ErrorResponseMiddleware.notFoundReason)
                }
            }
        }

        @Test("Un corps mal formé répond 400 avec un message générique, sans détail interne")
        func malformedBodyIsGeneric() async throws {
            try await withTestApp { app in
                // Arrange : une route de test qui lit un corps JSON
                struct Probe: Content { let name: String }
                app.post("probe") { req async throws -> HTTPStatus in
                    _ = try req.content.decode(Probe.self)
                    return .noContent
                }

                // Act : envoyer un JSON cassé
                try await app.testing().test(.POST, "/probe", beforeRequest: { req in
                    req.headers.contentType = .json
                    req.body = ByteBuffer(string: "{\"name\": ")
                }) { res async throws in
                    // Assert : 400 et message générique
                    #expect(res.status == .badRequest)
                    let body = try res.content.decode(ErrorResponseDTO.self)
                    #expect(body.reason == ErrorResponseMiddleware.malformedBodyReason)
                }
            }
        }

        @Test("Une origine non autorisée ne reçoit pas l'accès CORS")
        func corsRejectsUnknownOrigin() async throws {
            try await withTestApp { app in
                // Témoin : l'origine autorisée reçoit l'accès (le CORS est bien actif)
                try await app.testing().test(.GET, "/health", beforeRequest: { req in
                    req.headers.replaceOrAdd(name: .origin, value: "http://localhost:8080")
                }) { res async in
                    #expect(res.headers.first(name: .accessControlAllowOrigin) == "http://localhost:8080")
                }

                // Act : requête venant d'une origine inconnue
                try await app.testing().test(.GET, "/health", beforeRequest: { req in
                    req.headers.replaceOrAdd(name: .origin, value: "https://evil.example")
                }) { res async in
                    // Assert : l'origine n'est pas renvoyée comme autorisée
                    #expect(res.headers.first(name: .accessControlAllowOrigin) != "https://evil.example")
                    #expect(res.headers.first(name: .accessControlAllowOrigin) != "*")
                }
            }
        }

        @Test("Un réglage de connexion manquant arrête l'API en le nommant, sans afficher de secret")
        func missingSettingIsNamed() throws {
            // Arrange : tous les réglages sauf DATABASE_HOST, avec un mot de passe secret
            let values = ["DATABASE_USERNAME": "root", "DATABASE_PASSWORD": "s3cr3t", "DATABASE_TEST_NAME": "zakfit_test"]

            // Act : charger les réglages
            let error = try #require(throws: SettingsError.self) {
                try Settings.load(for: .testing, read: { values[$0] })
            }

            // Assert : le message nomme le réglage et n'affiche pas le mot de passe
            let message = String(describing: error)
            #expect(message.contains("DATABASE_HOST"))
            #expect(!message.contains("s3cr3t"))
        }
    }
}
