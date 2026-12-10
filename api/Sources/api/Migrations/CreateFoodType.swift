import Fluent
import FluentSQL

/// Table food_types (pdm.sql) : familles d'aliments (liste fixe).
struct CreateFoodType: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema("food_types")
            .id()
            .field("name", .sql(raw: "VARCHAR(50)"), .required, .sql(raw: "UNIQUE"))
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("food_types").delete()
    }
}
