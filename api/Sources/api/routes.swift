import Vapor

func routes(_ app: Application) throws {
    try app.register(collection: HealthController())

    //GET /openapi.yaml (documentation lue par Swagger UI, /docs)
    app.get("openapi.yaml") { req async throws -> Response in
        let path = app.directory.workingDirectory + "openapi.yaml"
        return try await req.fileio.asyncStreamFile(at: path, mediaType: HTTPMediaType(type: "application", subType: "yaml"))
    }
}
