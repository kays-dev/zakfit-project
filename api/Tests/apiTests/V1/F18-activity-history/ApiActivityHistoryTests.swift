// Tests de la story api-activity-history (F18) : liste et semaine, filtres, tri et périodes, paramètres invalides, accès.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F18 · api-activity-history : séances filtrées et triées", .serialized)
    struct ApiActivityHistoryTests {
        
        @Test("La semaine du jour de référence renvoie les séances les plus récentes d'abord, le résumé, les minutes par jour (heure de Paris), l'objectif hebdomadaire et les types déjà enregistrés (200)")
        func testWeekReturnsActivitiesSummaryAndWeek() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createWeek(for: user, on: app.db)
                try await createGoal(for: user, day: "2026-12-01", sessions: 4, minutes: 180, on: app.db)
                let token = try makeToken(for: try user.requireID())
                
                // Act : agir
                try await app.testing().test(.GET, "/main/activities?date=2026-12-16&tz=Europe/Paris", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    #expect(res.status == .ok, "\(res.body.string)")
                    let history = try res.content.decode(ActivityHistoryResponseDTO.self)
                    // Lundi 14 à Paris : 13/12 23:30 UTC compte ; dimanche 13 (semaine précédente) non
                    #expect(history.activities.map(\.durationMin) == [45, 60, 30, 20])
                    #expect(history.activities.first?.activityType.name == "running" && history.activities.first?.burnedCalories == 410)
                    #expect(history.summary == ActivityTotalDTO(sessions: 4, minutes: 155))
                    #expect(history.week.start == "2026-12-14")
                    #expect(history.week.days.map(\.minutes) == [50, 60, 0, 45, 0, 0, 0])
                    #expect(history.week.days.last?.date == "2026-12-20")
                    #expect(history.week.total == ActivityTotalDTO(sessions: 4, minutes: 155))
                    #expect(history.week.goal == WeekGoalDTO(sessions: 4, activeMinutes: 180))
                    // Tous les types déjà enregistrés, même hors période, rangés par famille (course, vélo, musculation, yoga)
                    #expect(history.usedTypes.map(\.name) == ["running", "cycling", "strength_training", "yoga"])
                    
                })
                
            }
        }
        
        @Test("Les filtres par type et par durée minimale se combinent et réduisent la liste ; la semaine reste entière")
        func testFiltersCombine() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createWeek(for: user, on: app.db)
                let running = try #require(try await ActivityType.query(on: app.db).filter(\.$name == "running").first()?.requireID())
                let token = try makeToken(for: try user.requireID())
                
                for (query, expected) in [("type=\(running)", [45, 20]), ("minDuration=45", [45, 60]), ("type=\(running)&minDuration=30", [45]), ("type=\(running)&minDuration=90", [])] {
                    
                    // Act : agir
                    try await app.testing().test(.GET, "/main/activities?date=2026-12-16&tz=Europe/Paris&\(query)", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .ok, "\(query) \(res.body.string)")
                        let history = try res.content.decode(ActivityHistoryResponseDTO.self)
                        #expect(history.activities.map(\.durationMin) == expected, "\(query)")
                        #expect(history.summary.minutes == expected.reduce(0, +), "\(query)")
                        #expect(history.week.total.sessions == 4, "\(query)")
                        
                    })
                    
                }
                
            }
        }
        
        @Test("Le tri suit la date, le type ou la durée ; la période prend le jour, la semaine ou le mois du jour de référence dans le fuseau de l'iPhone")
        func testSortAndPeriods() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                try await createWeek(for: user, on: app.db)
                let token = try makeToken(for: try user.requireID())
                let cases = [
                    ("date=2026-12-16&sort=date_asc", [20, 30, 60, 45]),
                    // À durée égale, les plus récentes d'abord
                    ("date=2026-12-16&sort=duration", [60, 45, 30, 20]),
                    // Par famille de type : running (45 puis 20), strength_training, yoga
                    ("date=2026-12-16&sort=type", [45, 20, 60, 30]),
                    ("date=2026-12-14&period=day", [30, 20]),
                    ("date=2026-12-16&period=month", [45, 60, 30, 20, 47]),
                    // Semaine du 7 au 13 : le vélo du dimanche seulement
                    ("date=2026-12-13&period=week", [47])
                ]
                
                for (query, expected) in cases {
                    
                    // Act : agir
                    try await app.testing().test(.GET, "/main/activities?tz=Europe/Paris&\(query)", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .ok, "\(query) \(res.body.string)")
                        let history = try res.content.decode(ActivityHistoryResponseDTO.self)
                        #expect(history.activities.map(\.durationMin) == expected, "\(query)")
                        
                    })
                    
                }
                
            }
        }
        
        @Test("Période, tri, date, fuseau, type ou durée minimale inconnus ou mal formés : 400, le message nomme le champ")
        func testInvalidQueryIsRefused() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let token = try makeToken(for: try user.requireID())
                let cases = [
                    ("period=year", "Période : jour, semaine ou mois"),
                    ("sort=name", "Tri : date, type ou durée"),
                    ("date=16/12/2026", "Date au format AAAA-MM-JJ"),
                    ("tz=Mars/Olympus", "Fuseau horaire inconnu"),
                    ("type=course", "Type d'activité à choisir dans la liste"),
                    ("type=\(UUID())", "Type d'activité à choisir dans la liste"),
                    ("minDuration=0", "Durée minimale : un nombre de minutes positif"),
                    ("minDuration=longtemps", "Durée minimale : un nombre de minutes positif")
                ]
                
                for (query, reason) in cases {
                    
                    // Act : agir
                    try await app.testing().test(.GET, "/main/activities?\(query)", beforeRequest: { req in
                        
                        req.headers.bearerAuthorization = BearerAuthorization(token: token)
                        
                    }, afterResponse: { res in
                        
                        // Assert : vérifier
                        #expect(res.status == .badRequest, "\(query)")
                        #expect(res.body.string.contains(reason), "\(query) \(res.body.string)")
                        
                    })
                    
                }
                
            }
        }
        
        @Test("Sans jeton ou avec un jeton expiré : 401 ; les séances, les types et l'objectif d'un autre ne sont jamais renvoyés")
        func testAccessAndOwnActivitiesOnly() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                let user = try await createUser(on: app.db)
                let other = try await createUser(on: app.db, email: "autre@zakfit.app")
                try await createWeek(for: other, on: app.db)
                try await createGoal(for: other, day: "2026-12-01", sessions: 5, minutes: 300, on: app.db)
                let token = try makeToken(for: try user.requireID())
                let expired = try makeToken(for: try user.requireID(), expiration: Date().addingTimeInterval(-60))
                let path = "/main/activities?date=2026-12-16&tz=Europe/Paris"
                
                // Act + Assert : sans jeton, puis jeton expiré
                try await app.testing().test(.GET, path, afterResponse: { res in
                    
                    #expect(res.status == .unauthorized)
                    
                })
                try await app.testing().test(.GET, path, beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: expired)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .unauthorized)
                    
                })
                
                // Act + Assert : mes séances seulement ; rien de l'autre compte
                try await app.testing().test(.GET, path, beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    let history = try res.content.decode(ActivityHistoryResponseDTO.self)
                    #expect(history.activities.isEmpty && history.summary == ActivityTotalDTO(sessions: 0, minutes: 0))
                    #expect(history.week.days.map(\.minutes) == [0, 0, 0, 0, 0, 0, 0] && history.week.goal == nil)
                    #expect(history.usedTypes.isEmpty)
                    
                })
                
            }
        }
        
    }
}

extension DatabaseTests.ApiActivityHistoryTests {
    
    //MARK: F18(consulter l'historique des activités) helpers
    
    //Créer un compte directement en base
    private func createUser(on db: any Database, email: String = "kayla@zakfit.app") async throws -> User {
        
        let user = User(firstName: "Kayla", lastName: "Stanford", email: email, passwordHash: try Bcrypt.hash("MotDePasse2026"))
        try await user.save(on: db)
        
        return user
        
    }
    
    //Semaine du lundi 14 au dimanche 20 décembre 2026 (heure de Paris), plus une séance le dimanche 13
    private func createWeek(for user: User, on db: any Database) async throws {
        
        try await createActivity("running", for: user, at: "2026-12-17T17:30:00Z", minutes: 45, calories: 410, on: db)
        try await createActivity("strength_training", for: user, at: "2026-12-15T11:15:00Z", minutes: 60, calories: 320, on: db)
        try await createActivity("yoga", for: user, at: "2026-12-14T06:45:00Z", minutes: 30, calories: nil, on: db)
        // 13/12 23:30 UTC = lundi 14 à 00:30, heure de Paris
        try await createActivity("running", for: user, at: "2026-12-13T23:30:00Z", minutes: 20, calories: nil, on: db)
        try await createActivity("cycling", for: user, at: "2026-12-13T09:00:00Z", minutes: 47, calories: 380, on: db)
        
    }
    
    //Identifiants des types du jeu de données (database/seed.sql), rangés par famille
    private var familyIDs: [String: UUID?] { ["running": UUID(uuidString: "A5000000-0000-0000-0000-000000000004"), "cycling": UUID(uuidString: "A5000000-0000-0000-0000-000000000005"), "strength_training": UUID(uuidString: "A5000000-0000-0000-0000-00000000000C"), "yoga": UUID(uuidString: "A5000000-0000-0000-0000-000000000010")] }
    
    //Créer une séance d'un type (créé au besoin) à un instant donné (ISO 8601, UTC)
    private func createActivity(_ typeName: String, for user: User, at instant: String, minutes: Int, calories: Int?, on db: any Database) async throws {
        
        let type = try await ActivityType.query(on: db).filter(\.$name == typeName).first() ?? ActivityType()
        
        if type.id == nil {
            
            // Identifiants du jeu de données : leur ordre est celui des familles
            type.id = familyIDs[typeName] ?? nil
            type.name = typeName
            type.met = 5
            try await type.save(on: db)
            
        }
        
        let activity = Activity()
        activity.$user.id = try user.requireID()
        activity.$activityType.id = try type.requireID()
        activity.performedAt = try #require(ISO8601DateFormatter().date(from: instant))
        activity.durationMin = minutes
        activity.burnedCalories = calories
        try await activity.save(on: db)
        
    }
    
    //Créer un objectif avec des cibles hebdomadaires directement en base
    private func createGoal(for user: User, day: String, sessions: Int, minutes: Int, on db: any Database) async throws {
        
        let goal = Goal()
        goal.$user.id = try user.requireID()
        goal.startDate = try GoalDay.day(from: day)
        goal.calorieMode = .manual
        goal.dailyCalories = 2000
        goal.weeklySessions = sessions
        goal.weeklyActiveMinutes = minutes
        try await goal.save(on: db)
        
    }
    
}
