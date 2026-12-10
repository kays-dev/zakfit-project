// Documentation de l'API : fichier OpenAPI lu par Swagger UI (Public/docs, servi à /docs).

import Vapor

struct DocsController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTE TECHNIQUE (RACINE)
        
        //GET /openapi.yaml
        routes.get("openapi.yaml", use: show)
        
    }
    
    @Sendable
    func show(req: Request) async throws -> Response {
        
        let path = req.application.directory.workingDirectory + "openapi.yaml"
        
        return try await req.fileio.asyncStreamFile(at: path, mediaType: HTTPMediaType(type: "application", subType: "yaml"))
        
    }
    
}
