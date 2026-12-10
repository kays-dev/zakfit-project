// Réglages de l'API lus dans l'environnement (fichier api/.env).

import Vapor

struct Settings {
    
    var databaseHost: String
    var databasePort: Int
    var databaseUsername: String
    var databasePassword: String
    var databaseName: String
    var allowedOrigins: [String]
    
    //Lire les réglages : s'arrête sur le premier réglage obligatoire absent (read est remplaçable pour les tests)
    static func load(for environment: Environment, read: (String) -> String? = { Environment.get($0) }) throws -> Settings {
        
        //Réglage obligatoire : absent = arrêt de l'API
        func required(_ key: String) throws -> String {
            
            guard let value = read(key) else {
                
                throw SettingsError.missing(key)
                
            }
            
            return value
            
        }
        
        //Réglage obligatoire et non vide : une clé de signature vide permettrait de falsifier les jetons
        func requiredNotEmpty(_ key: String) throws -> String {
            
            let value = try required(key)
            
            guard !value.isEmpty else {
                
                throw SettingsError.empty(key)
                
            }
            
            return value
            
        }
        
        // Les tests utilisent leur propre base
        let nameKey = environment == .testing ? "DATABASE_TEST_NAME" : "DATABASE_NAME"
        let origins = read("CORS_ALLOWED_ORIGINS") ?? "http://localhost:8080"
        
        let settings = Settings(
            databaseHost: try required("DATABASE_HOST"),
            databasePort: read("DATABASE_PORT").flatMap(Int.init) ?? 3306,
            databaseUsername: try required("DATABASE_USERNAME"),
            // Peut être vide (MariaDB de XAMPP), mais doit être déclaré
            databasePassword: try required("DATABASE_PASSWORD"),
            databaseName: try required(nameKey),
            allowedOrigins: origins.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        )
        
        // Clé de signature des jetons : vérifiée au démarrage, lue ensuite par Secrets
        _ = try requiredNotEmpty("JWT_SECRET")
        
        return settings
        
    }
    
}
