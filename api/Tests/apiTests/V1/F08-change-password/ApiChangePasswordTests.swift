// Tests de la story api-change-password (F08) : changement réussi, session gardée, ancien faux, saisie invalide, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F08 · api-change-password : changer son mot de passe", .serialized)
    struct ApiChangePasswordTests {

        @Test("Avec le bon mot de passe actuel, le nouveau est enregistré haché (204) : l'ancien ne connecte plus, le nouveau oui")
        func testChangePasswordReplacesHash() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                try await app.testing().test(.PUT, "/main/me/password", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(ChangePasswordDTO(currentPassword: "MotDePasse2026", newPassword: "NouveauSecret2026"), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .noContent, "\(res.body.string)")

                })

                // Assert : vérifier
                // Haché en base (jamais en clair), l'ancien refusé et le nouveau accepté à la connexion
                let saved = try #require(try await User.find(user.id, on: app.db))
                #expect(saved.passwordHash != "NouveauSecret2026")
                #expect(try Bcrypt.verify("NouveauSecret2026", created: saved.passwordHash))
                try await app.testing().test(.POST, "/main/auth/login", beforeRequest: { req in

                    try req.content.encode(LoginDTO(email: "kayla@zakfit.app", password: "MotDePasse2026"), as: .json)

                }, afterResponse: { res in

                    #expect(res.status == .unauthorized)

                })
                try await app.testing().test(.POST, "/main/auth/login", beforeRequest: { req in

                    try req.content.encode(LoginDTO(email: "kayla@zakfit.app", password: "NouveauSecret2026"), as: .json)

                }, afterResponse: { res in

                    #expect(res.status == .ok)

                })

            }
        }

        @Test("Après le changement, la session reste ouverte : le même jeton lit toujours le profil")
        func testSessionStaysOpenAfterChange() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let token = try makeToken(for: try user.requireID())
                try await app.testing().test(.PUT, "/main/me/password", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(ChangePasswordDTO(currentPassword: "MotDePasse2026", newPassword: "NouveauSecret2026"), as: .json)

                }, afterResponse: { res in

                    #expect(res.status == .noContent)

                })

                // Act : agir
                try await app.testing().test(.GET, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .ok)

                })

            }
        }

        @Test("Un mot de passe actuel faux : rien ne change (400) avec un message générique")
        func testWrongCurrentPasswordChangesNothing() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                try await app.testing().test(.PUT, "/main/me/password", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(ChangePasswordDTO(currentPassword: "MauvaisSecret", newPassword: "NouveauSecret2026"), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .badRequest)
                    let reason = try res.content.decode(ErrorResponseDTO.self).reason
                    #expect(reason == "Mot de passe actuel incorrect.")

                })

                // Assert : vérifier
                let saved = try #require(try await User.find(user.id, on: app.db))
                #expect(try Bcrypt.verify("MotDePasse2026", created: saved.passwordHash))

            }
        }

        @Test("Un nouveau mot de passe de moins de 8 caractères ou un mot de passe actuel vide : 400 qui nomme le champ, rien ne change")
        func testInvalidInputChangesNothing() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let token = try makeToken(for: try user.requireID())
                let cases: [(dto: ChangePasswordDTO, message: String)] = [
                    (ChangePasswordDTO(currentPassword: "MotDePasse2026", newPassword: "court"), "Nouveau mot de passe de 8 caractères au minimum"),
                    (ChangePasswordDTO(currentPassword: "", newPassword: "NouveauSecret2026"), "Mot de passe actuel obligatoire")
                ]

                for invalid in cases {

                    // Act : agir
                    try await app.testing().test(.PUT, "/main/me/password", beforeRequest: { req in

                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        try req.content.encode(invalid.dto, as: .json)

                    }, afterResponse: { res in

                        // Assert : vérifier
                        #expect(res.status == .badRequest)
                        let reason = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(reason == invalid.message)

                    })

                }

                // Assert : vérifier
                let saved = try #require(try await User.find(user.id, on: app.db))
                #expect(try Bcrypt.verify("MotDePasse2026", created: saved.passwordHash))

            }
        }

        @Test("Sans jeton ou avec un jeton expiré : 401 ; seul le mot de passe du compte du jeton change")
        func testAccessIsLimitedToTokenOwner() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                let token = try makeToken(for: try user.requireID())
                let body = ChangePasswordDTO(currentPassword: "MotDePasse2026", newPassword: "NouveauSecret2026")

                // Act + Assert
                // Sans jeton, puis jeton expiré : 401
                try await app.testing().test(.PUT, "/main/me/password", beforeRequest: { req in

                    try req.content.encode(body, as: .json)

                }, afterResponse: { res in

                    #expect(res.status == .unauthorized)

                })
                try await app.testing().test(.PUT, "/main/me/password", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: expired)
                    try req.content.encode(body, as: .json)

                }, afterResponse: { res in

                    #expect(res.status == .unauthorized)

                })

                // Act : agir
                // Le jeton de Kayla change le mot de passe de Kayla
                try await app.testing().test(.PUT, "/main/me/password", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(body, as: .json)

                }, afterResponse: { res in

                    #expect(res.status == .noContent)

                })

                // Assert : vérifier
                // Le mot de passe de Noah n'a pas changé
                let savedOther = try #require(try await User.find(other.id, on: app.db))
                #expect(try Bcrypt.verify("MotDePasse2026", created: savedOther.passwordHash))

            }
        }

    }
}

extension DatabaseTests.ApiChangePasswordTests {

    //MARK: F08(changer son mot de passe) helpers

    //Créer un compte directement en base (mot de passe haché)
    private func createUser(on db: any Database, email: String = "kayla@zakfit.app") async throws -> User {

        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"))
        try await user.save(on: db)

        return user

    }

}
