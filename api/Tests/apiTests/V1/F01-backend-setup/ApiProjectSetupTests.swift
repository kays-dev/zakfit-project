// Tests de la story api-project-setup (F01) : démarrage, santé, documentation, erreurs, CORS, réglages.

@testable import api
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F01 · api-project-setup : l'API démarre reliée à la base", .serialized)
    struct ApiProjectSetupTests {

        @Test("GET /health répond 200 quand la base est joignable, et la documentation est consultable")
        func testHealthReturnsOkAndDocsAreServed() async throws {
            try await withTestApp { app in

                // Act : agir
                // Appeler la route de santé
                try await app.testing().test(.GET, "/health", afterResponse: { res in

                    // Assert : vérifier
                    // 200 et statut « ok »
                    #expect(res.status == .ok, "\(res.body.string)")
                    let health = try res.content.decode(HealthResponseDTO.self)
                    #expect(health.status == "ok")

                })
                // Assert : vérifier
                // Le fichier lu par Swagger UI est servi
                try await app.testing().test(.GET, "/openapi.yaml", afterResponse: { res in

                    #expect(res.status == .ok)
                    #expect(res.body.string.contains("openapi: 3"))

                })
            }
        }

        @Test("Une route inconnue répond 404 avec le format d'erreur de l'API")
        func testUnknownRouteReturnsNotFound() async throws {
            try await withTestApp { app in

                // Act : agir
                // Appeler une route qui n'existe pas
                try await app.testing().test(.GET, "/nope", afterResponse: { res in

                    // Assert : vérifier
                    // 404 et corps d'erreur standard
                    #expect(res.status == .notFound)
                    let body = try res.content.decode(ErrorResponseDTO.self)
                    #expect(body.reason == ErrorResponseMiddleware.notFoundReason)

                })
            }
        }

        @Test("Un corps mal formé répond 400 avec un message générique, sans détail interne")
        func testMalformedBodyReturnsGenericBadRequest() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Une route de test qui lit un corps JSON
                struct Probe: Content { let name: String }
                app.post("probe") { req async throws -> HTTPStatus in
                    _ = try req.content.decode(Probe.self)
                    return .noContent
                }

                // Act : agir
                // Envoyer un JSON cassé
                try await app.testing().test(.POST, "/probe", beforeRequest: { req in
                    req.headers.contentType = .json
                    req.body = ByteBuffer(string: "{\"name\": ")
                }, afterResponse: { res in

                    // Assert : vérifier
                    // 400 et message générique
                    #expect(res.status == .badRequest)
                    let body = try res.content.decode(ErrorResponseDTO.self)
                    #expect(body.reason == ErrorResponseMiddleware.malformedBodyReason)

                })
            }
        }

        @Test("Une origine non autorisée ne reçoit pas l'accès CORS")
        func testCorsRejectsUnknownOrigin() async throws {
            try await withTestApp { app in

                // Témoin : l'origine autorisée reçoit l'accès (le CORS est bien actif)
                try await app.testing().test(.GET, "/health", beforeRequest: { req in
                    req.headers.replaceOrAdd(name: .origin, value: "http://localhost:8080")
                }, afterResponse: { res in

                    #expect(res.headers.first(name: .accessControlAllowOrigin) == "http://localhost:8080")

                })

                // Act : agir
                // Requête venant d'une origine inconnue
                try await app.testing().test(.GET, "/health", beforeRequest: { req in
                    req.headers.replaceOrAdd(name: .origin, value: "https://evil.example")
                }, afterResponse: { res in

                    // Assert : vérifier
                    // L'origine n'est pas renvoyée comme autorisée
                    #expect(res.headers.first(name: .accessControlAllowOrigin) != "https://evil.example")
                    #expect(res.headers.first(name: .accessControlAllowOrigin) != "*")

                })
            }
        }

        @Test("Un réglage de connexion manquant arrête l'API en le nommant, sans afficher de secret")
        func testMissingSettingIsNamedWithoutSecret() throws {
            // Arrange : préparer
            // Les réglages de la base sauf DATABASE_HOST, avec un mot de passe secret
            let values = ["DATABASE_USERNAME": "root", "DATABASE_PASSWORD": "s3cr3t", "DATABASE_TEST_NAME": "zakfit_test"]

            // Act : agir
            // Charger les réglages
            let error = try #require(throws: SettingsError.self) {
                try Settings.load(for: .testing, read: { values[$0] })
            }

            // Assert : vérifier
            // Le message nomme le réglage et n'affiche pas le mot de passe
            let message = String(describing: error)
            #expect(message.contains("DATABASE_HOST"))
            #expect(!message.contains("s3cr3t"))
        }
    }
}
