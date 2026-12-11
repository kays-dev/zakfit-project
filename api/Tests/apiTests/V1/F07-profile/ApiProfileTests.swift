// Tests de la story api-profile (F07) : modification partielle, nouveau poids, e-mail déjà pris, saisie invalide, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F07 · api-profile : lire et modifier son profil", .serialized)
    struct ApiProfileTests {

        @Test("Seules les valeurs envoyées changent, le profil mis à jour est renvoyé, et null efface l'orientation nutritionnelle")
        func testUpdateChangesOnlySentFields() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Un compte avec une taille et une orientation nutritionnelle
                let user = try await createUser(on: app.db, email: "kayla@zakfit.app")
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                // Changer le genre et le niveau d'activité seulement
                try await app.testing().test(.PATCH, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(UpdateUserDTO(gender: .female, activityLevel: .active), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    // 200, nouvelles valeurs renvoyées, le reste inchangé, pas de mot de passe
                    #expect(res.status == .ok, "\(res.body.string)")
                    #expect(!res.body.string.contains("password"))
                    let profile = try res.content.decode(UserResponseDTO.self)
                    #expect(profile.gender == .female)
                    #expect(profile.activityLevel == .active)
                    #expect(profile.firstName == "Kayla")
                    #expect(profile.heightCm == 168)
                    #expect(profile.nutritionPlan == .highProtein)

                })

                // Act : agir
                // Effacer l'orientation nutritionnelle (null explicite)
                try await app.testing().test(.PATCH, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    req.headers.contentType = .json
                    req.body = ByteBuffer(string: #"{"nutritionPlan": null}"#)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let value = try res.content.decode(UserResponseDTO.self).nutritionPlan
                    #expect(value == nil)

                })

                // Assert : vérifier
                // En base aussi
                let saved = try #require(try await User.find(user.id, on: app.db))
                #expect(saved.gender == .female && saved.activityLevel == .active && saved.nutritionPlan == nil && saved.heightCm == 168)

            }
        }

        @Test("Un poids entre 30 et 300 kg crée une pesée datée d'aujourd'hui, renvoyée comme dernier poids")
        func testNewWeightCreatesWeighIn() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db, email: "kayla@zakfit.app")
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                try await app.testing().test(.PATCH, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(UpdateUserDTO(weightKg: 68.5), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let value = try res.content.decode(UserResponseDTO.self).weightKg
                    #expect(value == 68.5)

                })

                // Assert : vérifier
                // Une pesée de l'utilisateur, datée de maintenant ; la lecture du profil la renvoie
                let weighIn = try #require(try await WeighIn.query(on: app.db).first())
                #expect(weighIn.$user.id == user.id && weighIn.weightKg == 68.5)
                #expect(abs(weighIn.weighedAt.timeIntervalSinceNow) < 60)
                try await app.testing().test(.GET, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    #expect(res.status == .ok)
                    let value = try res.content.decode(UserResponseDTO.self).weightKg
                    #expect(value == 68.5)

                })

            }
        }

        @Test("Un e-mail déjà pris, quelle que soit sa casse, répond 409 sans rien modifier ; accepté, il est enregistré en minuscules")
        func testTakenEmailReturnsConflict() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Deux comptes
                let user = try await createUser(on: app.db, email: "kayla@zakfit.app")
                _ = try await createUser(on: app.db, email: "noah@zakfit.app")
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                // Prendre l'e-mail de l'autre compte, en majuscules, avec un autre changement
                try await app.testing().test(.PATCH, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(UpdateUserDTO(email: "NOAH@ZakFit.app", gender: .female), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .conflict)
                    let value = try res.content.decode(ErrorResponseDTO.self).reason
                    #expect(value == "Cet e-mail est déjà utilisé.")

                })

                // Assert : vérifier
                // Rien n'a changé
                var saved = try #require(try await User.find(user.id, on: app.db))
                #expect(saved.email == "kayla@zakfit.app" && saved.gender == .unspecified)

                // Act : agir
                // Un e-mail libre, en majuscules
                try await app.testing().test(.PATCH, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(UpdateUserDTO(email: "Kayla.Stanford@ZakFit.app"), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let value = try res.content.decode(UserResponseDTO.self).email
                    #expect(value == "kayla.stanford@zakfit.app")

                })
                saved = try #require(try await User.find(user.id, on: app.db))
                #expect(saved.email == "kayla.stanford@zakfit.app")

            }
        }

        @Test("Une valeur hors bornes, hors liste ou trop longue répond 400, nomme le champ, et ne modifie rien")
        func testInvalidValuesReturnBadRequest() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db, email: "kayla@zakfit.app")
                let token = try makeToken(for: try user.requireID())
                let cases: [(body: String, message: String)] = [
                    (#"{"heightCm": 99, "gender": "female"}"#, "Taille entre 100 et 250 cm"),
                    (#"{"weightKg": 301}"#, "Poids entre 30 et 300 kg"),
                    (#"{"birthDate": "2020-01-01T12:00:00Z"}"#, "Date de naissance pour un âge entre 15 et 100 ans"),
                    (#"{"gender": "other"}"#, "Genre à choisir dans la liste"),
                    (#"{"nutritionPlan": "carnivore"}"#, "Orientation nutritionnelle à choisir dans la liste"),
                    ("{\"firstName\": \"\(String(repeating: "a", count: 51))\"}", "Prénom obligatoire (50 caractères au maximum)"),
                    (#"{"email": "pas-un-email"}"#, "E-mail au format nom@exemple.fr (255 caractères au maximum)")
                ]

                for invalid in cases {

                    // Act : agir
                    try await app.testing().test(.PATCH, "/main/me", beforeRequest: { req in

                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        req.headers.contentType = .json
                        req.body = ByteBuffer(string: invalid.body)

                    }, afterResponse: { res in

                        // Assert : vérifier
                        #expect(res.status == .badRequest, "\(invalid.body)")
                        let value = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(value == invalid.message)

                    })

                }

                // Assert : vérifier
                // Rien n'a changé, aucune pesée
                let saved = try #require(try await User.find(user.id, on: app.db))
                #expect(saved.heightCm == 168 && saved.gender == .unspecified && saved.firstName == "Kayla")
                let value = try await WeighIn.query(on: app.db).count()
                #expect(value == 0)

            }
        }

        @Test("Sans jeton ou avec un jeton expiré : 401 ; le profil est toujours celui du jeton, jamais celui d'un autre")
        func testAccessIsLimitedToTokenOwner() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db, email: "kayla@zakfit.app")
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                let token = try makeToken(for: try user.requireID())

                // Act + Assert
                // Sans jeton, puis avec un jeton expiré : 401 en lecture comme en modification
                for method in [HTTPMethod.GET, .PATCH] {

                    try await app.testing().test(method, "/main/me", afterResponse: { res in

                        #expect(res.status == .unauthorized)

                    })
                    try await app.testing().test(method, "/main/me", beforeRequest: { req in

                        req.headers.bearerAuthorization = BearerAuthorization(token: expired)

                    }, afterResponse: { res in

                        #expect(res.status == .unauthorized)

                    })

                }

                // Act : agir
                // Le jeton de Kayla lit et modifie le profil de Kayla
                try await app.testing().test(.GET, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    let value = try res.content.decode(UserResponseDTO.self).id

                    #expect(value == user.id)

                })
                try await app.testing().test(.PATCH, "/main/me", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(UpdateUserDTO(gender: .male, weightKg: 80), as: .json)

                }, afterResponse: { res in

                    let value = try res.content.decode(UserResponseDTO.self).id

                    #expect(value == user.id)

                })

                // Assert : vérifier
                // Le compte de Noah n'a pas bougé, et n'a aucune pesée
                let savedOther = try #require(try await User.find(other.id, on: app.db))
                #expect(savedOther.gender == .unspecified)
                let otherWeighIns = try await WeighIn.query(on: app.db).filter(\.$user.$id == other.requireID()).count()
                #expect(otherWeighIns == 0)

            }
        }

    }
}

extension DatabaseTests.ApiProfileTests {

    //MARK: F07(gérer son profil) helpers

    //Créer un compte directement en base, avec une taille et une orientation nutritionnelle
    private func createUser(on db: any Database, email: String) async throws -> User {

        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"))
        user.heightCm = 168
        user.nutritionPlan = .highProtein
        try await user.save(on: db)

        return user

    }

}
