// Tests de la story api-log-in (F05) : connexion réussie, mot de passe faux, e-mail inconnu, champ vide, jeton utilisable.

@testable import api
import Fluent
import JWT
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F05 · api-log-in : se connecter", .serialized)
    struct ApiLogInTests {

        @Test("Le bon e-mail, quelle que soit sa casse, et le bon mot de passe donnent un jeton de 30 jours et le profil sans mot de passe")
        func testLoginReturnsTokenAndProfile() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Un compte existe en base
                let user = try await createUser(on: app.db)

                // Act : agir
                // Se connecter avec l'e-mail en majuscules
                try await app.testing().test(.POST, "/main/auth/login", beforeRequest: { req in

                    try req.content.encode(LoginDTO(email: "KAYLA@ZakFit.app", password: "MotDePasse2026"), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    // 200, jeton de l'utilisateur valable environ 30 jours, pas de mot de passe
                    #expect(res.status == .ok, "\(res.body.string)")
                    #expect(!res.body.string.contains("password"))
                    let response = try res.content.decode(AuthResponseDTO.self)
                    #expect(response.user.id == user.id)
                    let payload = try JWTSigner.hs256(key: Secrets.jwt).verify(response.token, as: UserPayload.self)
                    #expect(payload.id == user.id)
                    #expect(abs(payload.expiration.timeIntervalSinceNow - 30 * 86_400) < 60)

                })
            }
        }

        @Test("Un mot de passe faux répond 401 « Identifiants invalides. »")
        func testWrongPasswordReturnsUnauthorized() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                _ = try await createUser(on: app.db)

                // Act : agir
                try await app.testing().test(.POST, "/main/auth/login", beforeRequest: { req in

                    try req.content.encode(LoginDTO(email: "kayla@zakfit.app", password: "MauvaisMotDePasse"), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .unauthorized)
                    let body = try res.content.decode(ErrorResponseDTO.self)
                    #expect(body.reason == "Identifiants invalides.")

                })
            }
        }

        @Test("Un e-mail inconnu donne exactement la même réponse qu'un mot de passe faux")
        func testUnknownEmailLooksLikeWrongPassword() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                _ = try await createUser(on: app.db)
                var wrongPassword: (HTTPStatus, ErrorResponseDTO)?
                var unknownEmail: (HTTPStatus, ErrorResponseDTO)?

                // Act : agir
                // Les deux tentatives
                try await app.testing().test(.POST, "/main/auth/login", beforeRequest: { req in

                    try req.content.encode(LoginDTO(email: "kayla@zakfit.app", password: "MauvaisMotDePasse"), as: .json)

                }, afterResponse: { res in

                    wrongPassword = (res.status, try res.content.decode(ErrorResponseDTO.self))

                })
                try await app.testing().test(.POST, "/main/auth/login", beforeRequest: { req in

                    try req.content.encode(LoginDTO(email: "inconnu@zakfit.app", password: "MauvaisMotDePasse"), as: .json)

                }, afterResponse: { res in

                    unknownEmail = (res.status, try res.content.decode(ErrorResponseDTO.self))

                })

                // Assert : vérifier
                // Même statut, même corps (comparé décodé : l'ordre des clés JSON peut varier)
                #expect(wrongPassword?.0 == .unauthorized)
                #expect(unknownEmail?.0 == wrongPassword?.0)
                #expect(unknownEmail?.1.reason == wrongPassword?.1.reason)
                #expect(unknownEmail?.1.error == wrongPassword?.1.error)

            }
        }

        @Test("Des champs vides répondent 400 avec un seul message générique")
        func testEmptyFieldReturnsBadRequest() async throws {
            try await withTestApp { app in

                // Act : agir
                // E-mail et mot de passe vides
                try await app.testing().test(.POST, "/main/auth/login", beforeRequest: { req in

                    try req.content.encode(LoginDTO(email: " ", password: ""), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .badRequest)
                    let body = try res.content.decode(ErrorResponseDTO.self)
                    #expect(body.reason == "Indique ton e-mail et ton mot de passe.")

                })
            }
        }

        @Test("Le jeton de connexion ouvre une route protégée")
        func testLoginTokenOpensProtectedRoute() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Un compte, et une route protégée de test
                let user = try await createUser(on: app.db)
                app.grouped("main").grouped(JWTMiddleware()).get("test-me") { req async throws -> String in

                    try req.auth.require(UserPayload.self).id.uuidString

                }
                var token = ""
                try await app.testing().test(.POST, "/main/auth/login", beforeRequest: { req in

                    try req.content.encode(LoginDTO(email: "kayla@zakfit.app", password: "MotDePasse2026"), as: .json)

                }, afterResponse: { res in

                    token = try res.content.decode(AuthResponseDTO.self).token

                })

                // Act : agir
                try await app.testing().test(.GET, "/main/test-me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    // Assert : vérifier
                    // L'utilisateur du jeton est reconnu
                    #expect(res.status == .ok)
                    #expect(res.body.string == user.id?.uuidString)

                })
            }
        }

    }
}

extension DatabaseTests.ApiLogInTests {

    //MARK: F05(se connecter) helpers

    //Créer un compte directement en base (e-mail en minuscules, mot de passe haché)
    private func createUser(on db: any Database) async throws -> User {

        let user = User(firstName: "Kayla", lastName: "Stanford", email: "kayla@zakfit.app", passwordHash: try Bcrypt.hash("MotDePasse2026"))
        try await user.save(on: db)

        return user

    }

}
