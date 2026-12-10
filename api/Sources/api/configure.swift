import Fluent
import FluentMySQLDriver
import Vapor

/// Configure l'application : base de données, JSON, middlewares, migrations, routes.
func configure(_ app: Application) async throws {
    let settings = try Settings.load(for: app.environment)

    // MariaDB de XAMPP en local, sans TLS. Les dates sont stockées en UTC.
    app.databases.use(DatabaseConfigurationFactory.mysql(
        hostname: settings.databaseHost,
        port: settings.databasePort,
        username: settings.databaseUsername,
        password: settings.databasePassword,
        database: settings.databaseName,
        tlsConfiguration: nil
    ), as: .mysql)

    // JSON : dates en UTC au format ISO 8601.
    ContentConfiguration.global.use(encoder: JSONEncoder.iso8601, for: .json)
    ContentConfiguration.global.use(decoder: JSONDecoder.iso8601, for: .json)

    // CORS en premier, puis les erreurs sans détail interne, puis Swagger UI (Public/).
    app.middleware = Middlewares()
    app.middleware.use(RouteLoggingMiddleware(logLevel: .info))
    app.middleware.use(CORSMiddleware(configuration: .init(
        allowedOrigin: .any(settings.allowedOrigins),
        allowedMethods: [.GET, .POST, .PUT, .PATCH, .DELETE, .OPTIONS],
        allowedHeaders: [.accept, .authorization, .contentType, .origin]
    )), at: .beginning)
    app.middleware.use(ErrorResponseMiddleware())
    app.middleware.use(FileMiddleware(
        publicDirectory: app.directory.publicDirectory,
        defaultFile: "index.html",
        directoryAction: .redirect
    ))

    // Migrations dans l'ordre de pdm.sql : chaque table après celles qu'elle référence.
    app.migrations.add([
        CreateUser(), CreateGoal(), CreateWeighIn(), CreateMealType(), CreateMeal(),
        CreateFoodType(), CreateFoodUnit(), CreateFood(), CreateFoodMeasure(), CreateMealItem(),
        CreateActivityType(), CreateActivity(),
    ] as [any Migration])

    try routes(app)
}

extension JSONEncoder {
    /// Encodeur de l'API : dates ISO 8601 en UTC.
    static var iso8601: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

extension JSONDecoder {
    /// Décodeur de l'API : dates ISO 8601, avec ou sans fraction de seconde.
    static var iso8601: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            if let date = try? Date(text, strategy: .iso8601.year().month().day().time(includingFractionalSeconds: true)) {
                return date
            }
            if let date = try? Date(text, strategy: .iso8601) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Date attendue au format ISO 8601.")
        }
        return decoder
    }
}
