// Tests de la story api-database-migrations (F01) : tables, contraintes, annulation, données de démo, dates.

@testable import api
import Fluent
import FluentMySQLDriver
import Foundation
import SQLKit
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("F01 · api-database-migrations : les migrations reproduisent la base", .serialized)
    struct ApiDatabaseMigrationsTests {

        @Test("Les migrations créent les 12 tables du script de création, avec toutes ses contraintes")
        func testMigrationsCreateTwelveTablesWithAllConstraints() async throws {
            try await withTestApp { app in

                // Act : agir
                // Lister les tables de la base de test
                let names = try await tableNames(app)

                // Assert : vérifier
                // Les 12 tables de pdm.sql, ni plus ni moins
                #expect(names == ["activities", "activity_types", "food_measures", "food_types", "food_units", "foods",
                                  "goals", "meal_items", "meal_types", "meals", "users", "weigh_ins"])

                // Assert : vérifier
                // Autant de contraintes de chaque sorte que dans pdm.sql
                #expect(try await constraintCounts(app) == ["CHECK": 33, "FOREIGN KEY": 12, "PRIMARY KEY": 12, "UNIQUE": 11])
            }
        }

        @Test("Une règle de contrôle refuse une valeur hors bornes (taille de 99 cm)")
        func testCheckConstraintRejectsOutOfRangeHeight() async throws {
            try await withTestApp { app in

                // Témoin : 100 cm, la borne basse, est accepté
                let valid = User(firstName: "Kayla", lastName: "Stanford", email: "kayla@zakfit.app", passwordHash: "hash")
                valid.heightCm = 100
                try await valid.save(on: app.db)

                // Arrange : préparer
                // Un utilisateur avec une taille sous la borne de 100 cm
                let user = User(firstName: "Zak", lastName: "Fit", email: "zak@zakfit.app", passwordHash: "hash")
                user.heightCm = 99

                // Act : agir
                // La base refuse l'enregistrement
                let error = await #expect(throws: (any Error).self) { try await user.save(on: app.db) }

                // Assert : vérifier
                // C'est bien la règle de la taille qui refuse
                #expect(String(describing: error).contains("chk_users_height_cm"))
            }
        }

        @Test("Annuler les migrations retire toutes les tables, dans l'ordre inverse, sans erreur")
        func testRevertDropsAllTables() async throws {
            try await withTestApp { app in

                // Act : agir
                // Annuler les migrations
                try await app.autoRevert()

                // Assert : vérifier
                // Plus aucune table
                #expect(try await tableNames(app).isEmpty)

                // Remettre les tables pour la fin du test
                try await app.autoMigrate()
            }
        }

        @Test("Les données de démo se lisent par les modèles : comptes, objectifs, pesées, aliments, repas, activités")
        func testDemoDataIsReadable() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Charger database/seed.sql dans la base de test
                try await loadSeed(app)

                // Act : agir
                // Lire chaque famille de données avec ses relations
                let users = try await User.query(on: app.db).all()
                let foods = try await Food.query(on: app.db).with(\.$measures).all()
                let meals = try await Meal.query(on: app.db).with(\.$items).with(\.$mealType).all()
                let activities = try await Activity.query(on: app.db).with(\.$activityType).all()
                let goals = try await Goal.query(on: app.db).all()
                let weighIns = try await WeighIn.query(on: app.db).all()

                // Assert : vérifier
                // Chaque famille a des données
                #expect(!users.isEmpty)
                #expect(!foods.isEmpty)
                #expect(meals.contains { !$0.items.isEmpty })
                #expect(!activities.isEmpty)
                #expect(!goals.isEmpty)
                #expect(!weighIns.isEmpty)
            }
        }

        @Test("Une date renvoyée par l'API est en UTC au format ISO 8601")
        func testDatesAreIso8601Utc() async throws {
            try await withTestApp { app in

                // Arrange : préparer
                // Une pesée enregistrée le 11/12/2026 à 07:30 UTC
                let user = User(firstName: "Kayla", lastName: "Stanford", email: "kayla@zakfit.app", passwordHash: "hash")
                try await user.save(on: app.db)
                let weighIn = WeighIn()
                weighIn.$user.id = try user.requireID()
                weighIn.weightKg = 72
                weighIn.weighedAt = Date(timeIntervalSince1970: 1_796_974_200)
                try await weighIn.save(on: app.db)

                // Act : agir
                // Relire la pesée et l'encoder comme une réponse JSON de l'API
                struct Probe: Content { let weighedAt: Date }
                let saved = try #require(try await WeighIn.find(weighIn.id, on: app.db))
                let json = try ContentConfiguration.global.requireEncoder(for: .json)
                var body = ByteBuffer()
                var headers = HTTPHeaders()
                try json.encode(Probe(weighedAt: saved.weighedAt), to: &body, headers: &headers)

                // Assert : vérifier
                // ISO 8601 avec le « Z » de l'UTC
                #expect(body.getString(at: 0, length: body.readableBytes) == #"{"weighedAt":"2026-12-11T07:30:00Z"}"#)

                // Assert : vérifier
                // En entrée, une date avec fraction de seconde est acceptée
                let decoder = try ContentConfiguration.global.requireDecoder(for: .json)
                let input = ByteBuffer(string: #"{"weighedAt":"2026-12-11T07:30:00.250Z"}"#)
                let decoded = try decoder.decode(Probe.self, from: input, headers: [:])
                #expect(decoded.weighedAt.timeIntervalSince1970 == 1_796_974_200.25)
            }
        }
    }
}

//MARK: F01(socle de l'API) helpers

/// Tables de la base courante, hors table de suivi des migrations, triées par nom.
private func tableNames(_ app: Application) async throws -> [String] {
    let sql = try #require(app.db as? any SQLDatabase)
    let rows = try await sql.raw("SELECT table_name AS name FROM information_schema.tables WHERE table_schema = DATABASE()").all()
    return try rows.map { try $0.decode(column: "name", as: String.self) }
        .filter { $0 != "_fluent_migrations" }
        .sorted()
}

/// Nombre de contraintes par sorte (CHECK, FOREIGN KEY, PRIMARY KEY, UNIQUE) dans la base courante,
/// hors table de suivi des migrations.
private func constraintCounts(_ app: Application) async throws -> [String: Int] {
    let sql = try #require(app.db as? any SQLDatabase)
    let rows = try await sql.raw("""
        SELECT constraint_type AS kind, COUNT(*) AS total FROM information_schema.table_constraints
        WHERE constraint_schema = DATABASE() AND table_name <> '_fluent_migrations'
        GROUP BY constraint_type
        """).all()
    return try Dictionary(uniqueKeysWithValues: rows.map {
        (try $0.decode(column: "kind", as: String.self), try $0.decode(column: "total", as: Int.self))

    })
}

/// Exécute database/seed.sql (sans son `USE zakfit;`) sur une seule connexion,
/// car le script garde des identifiants dans des variables SQL d'une instruction à l'autre.
private func loadSeed(_ app: Application) async throws {
    let path = app.directory.workingDirectory + "../database/seed.sql"
    let script = try String(contentsOfFile: path, encoding: .utf8)
    let statements = script
        .split(separator: "\n", omittingEmptySubsequences: false)
        .filter { !$0.hasPrefix("--") && !$0.hasPrefix("USE ") }
        .joined(separator: "\n")
        .components(separatedBy: ";\n")
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }

    let mysql = try #require(app.db as? any MySQLDatabase)
    try await mysql.withConnection { connection in
        statements.reduce(connection.eventLoop.makeSucceededVoidFuture()) { previous, statement in
            previous.flatMap { connection.simpleQuery(statement).map { _ in } }
        }
    }.get()
}
