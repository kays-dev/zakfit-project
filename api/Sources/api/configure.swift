// Configuration de l'API : base de données, JSON, middlewares, migrations, routes.

import Fluent
import FluentMySQLDriver
import Vapor

func configure(_ app: Application) async throws {
    
    let settings = try Settings.load(for: app.environment)
    
    
    // Base de données : MariaDB de XAMPP en local, sans TLS ; dates stockées en UTC
    app.databases.use(DatabaseConfigurationFactory.mysql(
        hostname: settings.databaseHost,
        port: settings.databasePort,
        username: settings.databaseUsername,
        password: settings.databasePassword,
        database: settings.databaseName,
        tlsConfiguration: nil
    ), as: .mysql)
    
    
    // JSON : dates en UTC au format ISO 8601
    ContentConfiguration.global.use(encoder: JSONEncoder.iso8601, for: .json)
    ContentConfiguration.global.use(decoder: JSONDecoder.iso8601, for: .json)
    
    
    // Configuration de CORS
    let corsConfiguration = CORSMiddleware.Configuration(
        // Origines autorisées : lues dans CORS_ALLOWED_ORIGINS
        allowedOrigin: .any(settings.allowedOrigins),
        // OPTIONS : nécessaire pour les requêtes preflight
        allowedMethods: [.GET, .POST, .PUT, .PATCH, .DELETE, .OPTIONS],
        allowedHeaders: [.accept, .authorization, .contentType, .origin]
    )
    
    // Middlewares : journal, puis CORS avant les erreurs (sinon les réponses d'erreur partent sans en-têtes CORS),
    // puis les erreurs sans détail interne, puis Swagger UI (Public/)
    app.middleware = .init()
    app.middleware.use(RouteLoggingMiddleware(logLevel: .info))
    app.middleware.use(CORSMiddleware(configuration: corsConfiguration))
    app.middleware.use(ErrorResponseMiddleware())
    app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory, defaultFile: "index.html", directoryAction: .redirect))
    
    
    // Migrations dans l'ordre de pdm.sql : chaque table après celles qu'elle référence
    app.migrations.add(CreateUser())
    
    app.migrations.add(CreateGoal())
    
    app.migrations.add(CreateWeighIn())
    
    app.migrations.add(CreateMealType())
    
    app.migrations.add(CreateMeal())
    
    app.migrations.add(CreateFoodType())
    
    app.migrations.add(CreateFoodUnit())
    
    app.migrations.add(CreateFood())
    
    app.migrations.add(CreateFoodMeasure())
    
    app.migrations.add(CreateMealItem())
    
    app.migrations.add(CreateActivityType())
    
    app.migrations.add(CreateActivity())
    
    
    // Routes
    try routes(app)
    
}

extension JSONEncoder {
    
    //Encodeur de l'API : dates ISO 8601 en UTC
    static var iso8601: JSONEncoder {
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        
        return encoder
        
    }
    
}

extension JSONDecoder {
    
    //Décodeur de l'API : dates ISO 8601, avec ou sans fraction de seconde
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
