import Vapor

/// Réglages de l'API lus dans l'environnement (fichier `.env`).
struct Settings {
    let databaseHost: String
    let databasePort: Int
    let databaseUsername: String
    let databasePassword: String
    let databaseName: String
    let allowedOrigins: [String]

    /// Lit les réglages ; s'arrête sur le premier réglage obligatoire absent.
    /// `read` est injectable pour les tests.
    static func load(
        for environment: Environment,
        read: (String) -> String? = { Environment.get($0) }
    ) throws -> Settings {
        func required(_ key: String) throws -> String {
            guard let value = read(key) else { throw SettingsError.missing(key) }
            return value
        }

        // Les tests utilisent leur propre base.
        let nameKey = environment == .testing ? "DATABASE_TEST_NAME" : "DATABASE_NAME"
        let origins = read("CORS_ALLOWED_ORIGINS") ?? "http://localhost:8080"

        return Settings(
            databaseHost: try required("DATABASE_HOST"),
            databasePort: read("DATABASE_PORT").flatMap(Int.init) ?? 3306,
            databaseUsername: try required("DATABASE_USERNAME"),
            // Peut être vide (MariaDB de XAMPP), mais doit être déclaré.
            databasePassword: try required("DATABASE_PASSWORD"),
            databaseName: try required(nameKey),
            allowedOrigins: origins.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        )
    }
}

/// Erreur de démarrage : nomme le réglage, jamais sa valeur.
enum SettingsError: Error, Equatable, CustomStringConvertible {
    case missing(String)

    var description: String {
        switch self {
        case .missing(let key):
            "Réglage manquant : \(key). Ajoute-le dans api/.env (modèle : api/.env.example)."
        }
    }
}
