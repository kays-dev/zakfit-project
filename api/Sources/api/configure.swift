import Fluent
import FluentMySQLDriver
import Vapor

/// Configure l'application : base de données, migrations, routes.
func configure(_ app: Application) async throws {
    // Les tests utilisent une base à part.
    let databaseName = app.environment == .testing
        ? Environment.get("DATABASE_TEST_NAME") ?? "zakfit_test"
        : Environment.get("DATABASE_NAME") ?? "zakfit"

    // MariaDB de XAMPP en local, sans TLS.
    app.databases.use(DatabaseConfigurationFactory.mysql(
        hostname: Environment.get("DATABASE_HOST") ?? "127.0.0.1",
        port: Environment.get("DATABASE_PORT").flatMap(Int.init(_:)) ?? MySQLConfiguration.ianaPortNumber,
        username: Environment.get("DATABASE_USERNAME") ?? "root",
        password: Environment.get("DATABASE_PASSWORD") ?? "",
        database: databaseName,
        tlsConfiguration: nil
    ), as: .mysql)

    try routes(app)
}
