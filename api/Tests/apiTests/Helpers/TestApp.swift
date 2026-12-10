@testable import api
import Fluent
import VaporTesting

/// Lance l'app de test sur la base zakfit_test, avec les migrations,
/// puis annule les migrations et arrête l'app, même si le test échoue.
func withTestApp(_ test: (Application) async throws -> ()) async throws {
    let app = try await Application.make(.testing)
    do {
        try await configure(app)
        try await app.autoMigrate()
        try await test(app)
        try await app.autoRevert()
    } catch {
        try? await app.autoRevert()
        try await app.asyncShutdown()
        throw error
    }
    try await app.asyncShutdown()
}
