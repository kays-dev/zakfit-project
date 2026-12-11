// Tests de la story api-sign-up (F04) : compte créé avec pesée et objectif, calcul, e-mail déjà pris, saisie invalide, estimation.

@testable import api
import Fluent
import JWT
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F04 · api-sign-up : créer un compte", .serialized)
    struct ApiSignUpTests {

        @Test("L'inscription crée le compte, la première pesée et l'objectif automatique, et renvoie un jeton sans mot de passe")
        func testRegisterCreatesUserWeighInAndGoal() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Une inscription complète, e-mail en majuscules, avec un poids visé
                let body = registerBody(email: "Kayla.Stanford@ZakFit.app", targetWeightKg: 62)

                // Act : agir
                // S'inscrire
                try await app.testing().test(.POST, "/main/auth/register", beforeRequest: { req in

                    try req.content.encode(body, as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    // 201, e-mail en minuscules, genre non précisé, jeton de l'utilisateur, pas de mot de passe
                    #expect(res.status == .created, "\(res.body.string)")
                    #expect(!res.body.string.contains("password"))
                    let response = try res.content.decode(AuthResponseDTO.self)
                    #expect(response.user.email == "kayla.stanford@zakfit.app")
                    #expect(response.user.gender == .unspecified)
                    let payload = try JWTSigner.hs256(key: Secrets.jwt).verify(response.token, as: UserPayload.self)
                    #expect(payload.id == response.user.id)

                })

                // Assert : vérifier
                // En base : haché bcrypt, première pesée, objectif automatique calculé avec le poids visé
                let user = try #require(try await User.query(on: app.db).first())
                #expect(try Bcrypt.verify("MotDePasse2026", created: user.passwordHash))
                let weighIn = try #require(try await WeighIn.query(on: app.db).first())
                #expect(weighIn.$user.id == user.id && weighIn.weightKg == 70)
                let goal = try #require(try await Goal.query(on: app.db).first())
                #expect(goal.calorieMode == .auto)
                #expect(goal.dailyCalories == CalorieGoalCalculator.dailyCalories(weightKg: 70, heightCm: 168, age: CalorieGoalCalculator.age(birthDate: body.birthDate), gender: .unspecified, activityLevel: .moderate, healthGoal: .lose))
                #expect(goal.targetWeightKg == 62)

            }
        }

        @Test("Le calcul suit Mifflin-St Jeor (genre non précisé), arrondi à 10 kcal et ramené entre 800 et 6000")
        func testCalculatorFollowsMifflinStJeor() {

            // Arrange : préparer
            // 70 kg, 168 cm, 30 ans : BMR = 700 + 1050 − 150 − 78 = 1522
            // Act : agir
            let lose = CalorieGoalCalculator.dailyCalories(weightKg: 70, heightCm: 168, age: 30, gender: .unspecified, activityLevel: .moderate, healthGoal: .lose)
            let gain = CalorieGoalCalculator.dailyCalories(weightKg: 70, heightCm: 168, age: 30, gender: .female, activityLevel: .sedentary, healthGoal: .gain)
            let tiny = CalorieGoalCalculator.dailyCalories(weightKg: 30, heightCm: 100, age: 100, gender: .female, activityLevel: .sedentary, healthGoal: .lose)

            // Assert : vérifier
            // 1522 × 1,55 × 0,85 = 2005,2 → 2010 ; (1600 − 161) × 1,2 × 1,1 = 1439 × 1,32 = 1899,5 → 1900 ; très bas → 800
            #expect(lose == 2010)
            #expect(gain == 1900)
            #expect(tiny == 800)

        }

        @Test("Un e-mail déjà inscrit, quelle que soit sa casse, répond 409 et ne crée rien")
        func testTakenEmailReturnsConflict() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Un compte existe déjà en base avec cet e-mail
                try await User(firstName: "Kayla", lastName: "Stanford", email: "kayla@zakfit.app", passwordHash: try Bcrypt.hash("MotDePasse2026")).save(on: app.db)

                // Act : agir
                // S'inscrire avec le même e-mail en majuscules
                try await app.testing().test(.POST, "/main/auth/register", beforeRequest: { req in

                    try req.content.encode(registerBody(email: "KAYLA@zakfit.app"), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    // 409 avec le message attendu
                    #expect(res.status == .conflict)
                    let body = try res.content.decode(ErrorResponseDTO.self)
                    #expect(body.reason == "Cet e-mail est déjà utilisé.")

                })

                // Assert : vérifier
                // Toujours un seul compte, aucune pesée ni objectif
                #expect(try await User.query(on: app.db).count() == 1)
                #expect(try await Goal.query(on: app.db).count() == 0)
                #expect(try await WeighIn.query(on: app.db).count() == 0)

            }
        }

        @Test("Un mot de passe trop court répond 400, nomme le champ, et rien n'est enregistré")
        func testInvalidFieldReturnsBadRequestNamingField() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Une seule donnée invalide : le mot de passe
                var body = registerBody()
                body.password = "court"

                // Act : agir
                try await app.testing().test(.POST, "/main/auth/register", beforeRequest: { req in

                    try req.content.encode(body, as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    // 400 et un message qui nomme le champ
                    #expect(res.status == .badRequest)
                    let error = try res.content.decode(ErrorResponseDTO.self)
                    #expect(error.reason == "Mot de passe de 8 caractères au minimum")

                })

                // Assert : vérifier
                // Aucun compte créé
                #expect(try await User.query(on: app.db).count() == 0)

            }
        }

        @Test("L'estimation de l'étape 5 donne les mêmes calories que l'objectif créé à l'inscription")
        func testEstimateMatchesRegisteredGoal() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let body = registerBody()
                let estimate = EstimateGoalDTO(birthDate: body.birthDate, heightCm: body.heightCm, weightKg: body.weightKg, activityLevel: body.activityLevel, healthGoal: body.healthGoal)
                var estimated = 0

                // Act : agir
                // Demander l'estimation, puis s'inscrire avec les mêmes réponses
                try await app.testing().test(.POST, "/main/goals/estimate", beforeRequest: { req in

                    try req.content.encode(estimate, as: .json)

                }, afterResponse: { res in

                    #expect(res.status == .ok, "\(res.body.string)")
                    estimated = try res.content.decode(GoalEstimateResponseDTO.self).dailyCalories

                })
                try await app.testing().test(.POST, "/main/auth/register", beforeRequest: { req in

                    try req.content.encode(body, as: .json)

                }, afterResponse: { res in

                    #expect(res.status == .created)

                })

                // Assert : vérifier
                // Le chiffre affiché est celui enregistré, et rien n'a été créé par l'estimation seule
                let goal = try #require(try await Goal.query(on: app.db).first())
                #expect(goal.dailyCalories == estimated)
                #expect(try await Goal.query(on: app.db).count() == 1)

            }
        }

    }
}

extension DatabaseTests.ApiSignUpTests {

    //MARK: F04(s'inscrire) helpers

    //Inscription valide par défaut : 30 ans, 168 cm, 70 kg, activité modérée, perte de poids
    private func registerBody(email: String = "kayla@zakfit.app", targetWeightKg: Double? = nil) -> RegisterDTO {

        let birthDate = Calendar(identifier: .gregorian).date(byAdding: .year, value: -30, to: Date())!.addingTimeInterval(-86_400)

        return RegisterDTO(firstName: "Kayla", lastName: "Stanford", email: email, password: "MotDePasse2026", birthDate: birthDate, heightCm: 168, weightKg: 70, activityLevel: .moderate, dietaryRestriction: .noRestriction, healthGoal: .lose, targetWeightKg: targetWeightKg)

    }

}
