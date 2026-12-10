import Vapor

/// Documentation de l'API : le fichier OpenAPI lu par Swagger UI (Public/docs, servi à /docs).
struct DocsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        //GET /openapi.yaml
        routes.get("openapi.yaml", use: show)
    }

    func show(_ req: Request) async throws -> Response {
        let path = req.application.directory.workingDirectory + "openapi.yaml"
        return try await req.fileio.asyncStreamFile(at: path, mediaType: HTTPMediaType(type: "application", subType: "yaml"))
    }
}
