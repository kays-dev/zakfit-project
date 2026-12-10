// Route de santé : l'API répond et la base est joignable.

import Fluent
import SQLKit
import Vapor

struct HealthController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTE TECHNIQUE (RACINE)
        
        //GET /health
        routes.get("health", use: show)
        
    }
    
    @Sendable
    func show(req: Request) async throws -> HealthResponseDTO {
        
        try await checkDatabase(on: req)
        
        return HealthResponseDTO(status: "ok")
        
    }
    
}

extension HealthController {
    
    //MARK: F01(socle de l'API) helpers
    
    //Vérifier que la base répond à une requête simple
    private func checkDatabase(on req: Request) async throws {
        
        guard let sql = req.db as? any SQLDatabase else {
            
            throw HealthError.databaseUnavailable
            
        }
        
        do {
            
            try await sql.raw("SELECT 1").run()
            
        } catch {
            
            req.logger.report(error: error)
            throw HealthError.databaseUnavailable
            
        }
        
    }
    
}
