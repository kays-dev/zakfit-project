// Tests de la story api-goals (F10) : objectif enregistré, même jour remplacé, objectif d'un jour, saisie invalide, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F10 · api-goals : enregistrer ses objectifs", .serialized)
    struct ApiGoalsTests {

        @Test("Un objectif manuel valide s'applique à partir du jour envoyé (201) ; un poids visé effacé n'est pas repris de l'objectif précédent")
        func testCreateGoalAppliesFromStartDay() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Un objectif d'hier avec un poids visé
                let user = try await createUser(on: app.db)
                try await createGoal(for: user, day: day(-1), calories: 2000, targetWeightKg: 62, on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                // Objectif manuel d'aujourd'hui, sans poids visé
                try await app.testing().test(.POST, "/main/goals", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(CreateGoalDTO(startDate: noon(0), calorieMode: .manual, dailyCalories: 1900, proteinG: 130, carbsG: 200, fatG: 60, weeklySessions: 4, weeklyBurnedCalories: 1500, weeklyActiveMinutes: 180), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    #expect(res.status == .created, "\(res.body.string)")
                    let goal = try res.content.decode(GoalResponseDTO.self)
                    #expect(goal.dailyCalories == 1900 && goal.calorieMode == .manual)
                    #expect(goal.proteinG == 130 && goal.weeklySessions == 4 && goal.weeklyActiveMinutes == 180)
                    #expect(goal.targetWeightKg == nil)
                    #expect(goal.startDate == day(0))

                })

                // Assert : vérifier
                // L'objectif du jour est le nouveau
                try await app.testing().test(.GET, "/main/goals/current", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    #expect(res.status == .ok)
                    let current = try res.content.decode(GoalResponseDTO.self)
                    #expect(current.dailyCalories == 1900)

                })

            }
        }

        @Test("Un second objectif le même jour remplace le premier, les jours passés ne changent pas ; le mode automatique calcule depuis le profil")
        func testSameDayGoalReplacesAndAutoComputes() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Un objectif hier et un aujourd'hui
                let user = try await createUser(on: app.db)
                try await createGoal(for: user, day: day(-1), calories: 2000, on: app.db)
                try await createGoal(for: user, day: day(0), calories: 2100, on: app.db)
                let token = try makeToken(for: try user.requireID())

                // Act : agir
                // Nouvel objectif d'aujourd'hui en mode automatique
                try await app.testing().test(.POST, "/main/goals", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(CreateGoalDTO(startDate: noon(0), calorieMode: .auto), as: .json)

                }, afterResponse: { res in

                    // Assert : vérifier
                    // Calcul de Mifflin-St Jeor : femme, 70 kg, 168 cm, activité modérée, perte
                    #expect(res.status == .created, "\(res.body.string)")
                    let goal = try res.content.decode(GoalResponseDTO.self)
                    let expected = CalorieGoalCalculator.dailyCalories(weightKg: 70, heightCm: 168, age: CalorieGoalCalculator.age(birthDate: user.birthDate!), gender: .female, activityLevel: .moderate, healthGoal: .lose)
                    #expect(goal.calorieMode == .auto && goal.dailyCalories == expected)

                })

                // Assert : vérifier
                // Toujours deux objectifs : celui d'aujourd'hui remplacé, celui d'hier intact
                let goals = try await Goal.query(on: app.db).sort(\.$startDate).all()
                #expect(goals.count == 2)
                #expect(goals.first?.dailyCalories == 2000)
                #expect(goals.last?.calorieMode == .auto)

            }
        }

        @Test("L'objectif d'une date est le dernier dont la date de début est antérieure ou égale ; avant le premier : 404")
        func testCurrentGoalForADate() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Objectifs il y a 10 jours et il y a 3 jours
                let user = try await createUser(on: app.db)
                try await createGoal(for: user, day: day(-10), calories: 2000, on: app.db)
                try await createGoal(for: user, day: day(-3), calories: 1800, on: app.db)
                let token = try makeToken(for: try user.requireID())
                let cases: [(offset: Int, expected: Int?)] = [(-5, 2000), (-3, 1800), (0, 1800), (-20, nil)]

                for check in cases {

                    // Act : agir
                    try await app.testing().test(.GET, "/main/goals/current?date=\(text(day(check.offset)))", beforeRequest: { req in

                        req.headers.bearerAuthorization = BearerAuthorization(token: token)

                    }, afterResponse: { res in

                        // Assert : vérifier
                        if let expected = check.expected {

                            #expect(res.status == .ok)
                            let goal = try res.content.decode(GoalResponseDTO.self)
                            #expect(goal.dailyCalories == expected)

                        } else {

                            #expect(res.status == .notFound)

                        }

                    })

                }

            }
        }

        @Test("Une valeur hors bornes, un mode manuel sans calories, une date visée trop tôt ou un profil incomplet en automatique : 400 qui nomme le champ, rien n'est enregistré")
        func testInvalidGoalReturnsBadRequest() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let incomplete = User(firstName: "Léa", lastName: "Martin", email: "lea@zakfit.app", passwordHash: try Bcrypt.hash("MotDePasse2026"))
                try await incomplete.save(on: app.db)
                let token = try makeToken(for: try user.requireID())
                let today = text(day(0))
                let cases: [(token: String, body: String, message: String)] = [
                    (token, #"{"startDate":"\#(today)T12:00:00Z","calorieMode":"manual","dailyCalories":700}"#, "Objectif calorique entre 800 et 6000 kcal"),
                    (token, #"{"startDate":"\#(today)T12:00:00Z","calorieMode":"manual","dailyCalories":1900,"weeklySessions":22}"#, "Séances par semaine entre 0 et 21"),
                    (token, #"{"startDate":"\#(today)T12:00:00Z","calorieMode":"manual","dailyCalories":1900,"proteinG":1001}"#, "Protéines entre 0 et 1000 g"),
                    (token, #"{"startDate":"\#(today)T12:00:00Z","calorieMode":"manual"}"#, "Objectif calorique obligatoire en mode manuel (800 à 6000 kcal)"),
                    (token, #"{"startDate":"\#(today)T12:00:00Z","calorieMode":"manual","dailyCalories":1900,"targetDate":"\#(today)T12:00:00Z"}"#, "Date visée après la date de début"),
                    (try makeToken(for: try incomplete.requireID()), #"{"startDate":"\#(today)T12:00:00Z","calorieMode":"auto"}"#, "Calcul automatique impossible, profil incomplet : date de naissance · taille · poids · niveau d'activité")
                ]

                for invalid in cases {

                    // Act : agir
                    try await app.testing().test(.POST, "/main/goals", beforeRequest: { req in

                        req.headers.bearerAuthorization = BearerAuthorization(token: invalid.token)
                        req.headers.contentType = .json
                        req.body = ByteBuffer(string: invalid.body)

                    }, afterResponse: { res in

                        // Assert : vérifier
                        #expect(res.status == .badRequest, "\(invalid.body)")
                        let reason = try res.content.decode(ErrorResponseDTO.self).reason
                        #expect(reason == invalid.message)

                    })

                }

                // Assert : vérifier
                let count = try await Goal.query(on: app.db).count()
                #expect(count == 0)

            }
        }

        @Test("Sans jeton ou avec un jeton expiré : 401 ; chacun ne voit et ne modifie que ses objectifs")
        func testAccessIsLimitedToOwnGoals() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "noah@zakfit.app")
                try await createGoal(for: other, day: day(-1), calories: 3000, on: app.db)
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                let token = try makeToken(for: try user.requireID())

                // Act + Assert
                // Sans jeton, puis jeton expiré : 401 en lecture comme en écriture
                for (method, path) in [(HTTPMethod.GET, "/main/goals/current"), (.POST, "/main/goals")] {

                    try await app.testing().test(method, path, afterResponse: { res in

                        #expect(res.status == .unauthorized)

                    })
                    try await app.testing().test(method, path, beforeRequest: { req in

                        req.headers.bearerAuthorization = BearerAuthorization(token: expired)

                    }, afterResponse: { res in

                        #expect(res.status == .unauthorized)

                    })

                }

                // Act : agir
                // Kayla n'a pas d'objectif : celui de Noah ne lui est jamais renvoyé
                try await app.testing().test(.GET, "/main/goals/current", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)

                }, afterResponse: { res in

                    #expect(res.status == .notFound)

                })
                try await app.testing().test(.POST, "/main/goals", beforeRequest: { req in

                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    try req.content.encode(CreateGoalDTO(startDate: noon(0), calorieMode: .manual, dailyCalories: 1900), as: .json)

                }, afterResponse: { res in

                    #expect(res.status == .created)

                })

                // Assert : vérifier
                // L'objectif de Noah n'a pas bougé
                let otherGoals = try await Goal.query(on: app.db).filter(\.$user.$id == other.requireID()).all()
                #expect(otherGoals.count == 1 && otherGoals.first?.dailyCalories == 3000)

            }
        }

    }
}

extension DatabaseTests.ApiGoalsTests {

    //MARK: F10(définir ses objectifs) helpers

    //Créer un compte complet (femme, 168 cm, 30 ans, activité modérée, perte) avec une pesée de 70 kg
    private func createUser(on db: any Database, email: String = "kayla@zakfit.app") async throws -> User {

        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"), gender: .female)
        if let birthDate = Calendar(identifier: .gregorian).date(byAdding: .year, value: -30, to: Date()) { user.setBirthDate(birthDate) }
        user.heightCm = 168
        user.activityLevel = .moderate
        user.healthGoal = .lose
        try await user.save(on: db)

        let weighIn = WeighIn()
        weighIn.$user.id = try user.requireID()
        weighIn.weightKg = 70
        weighIn.weighedAt = Date()
        try await weighIn.save(on: db)

        return user

    }

    //Créer un objectif manuel directement en base
    private func createGoal(for user: User, day: Date, calories: Int, targetWeightKg: Double? = nil, on db: any Database) async throws {

        let goal = Goal()
        goal.$user.id = try user.requireID()
        goal.startDate = day
        goal.calorieMode = .manual
        goal.dailyCalories = calories
        goal.targetWeightKg = targetWeightKg
        try await goal.save(on: db)

    }

    //Jour à minuit UTC, décalé de n jours par rapport à aujourd'hui
    private func day(_ offset: Int) -> Date {

        GoalDay.startOfDay(Date().addingTimeInterval(Double(offset) * 86_400))

    }

    //Midi UTC du jour (ce que l'app envoie)
    private func noon(_ offset: Int) -> Date {

        day(offset).addingTimeInterval(12 * 3600)

    }

    //Jour au format AAAA-MM-JJ
    private func text(_ date: Date) -> String {

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"

        return formatter.string(from: date)

    }

}
