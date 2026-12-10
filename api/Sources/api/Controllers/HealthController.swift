import Fluent
import SQLKit
import Vapor

/// Route de santé : l'API répond et la base est joignable.
struct HealthController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        //GET /health
        routes.get("health", use: show)
    }

    func show(_ req: Request) async throws -> HealthResponseDTO {
        guard let sql = req.db as? any SQLDatabase else {
            throw Abort(.serviceUnavailable, reason: "Base de données indisponible.")
        }
        do {
            try await sql.raw("SELECT 1").run()
        } catch {
            req.logger.report(error: error)
            throw Abort(.serviceUnavailable, reason: "Base de données indisponible.")
        }
        return HealthResponseDTO(status: "ok")
    }
}

struct HealthResponseDTO: Content {
    let status: String
}
