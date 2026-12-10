import Fluent
import FluentSQL

/// Table food_units (pdm.sql) : unités de quantité (liste fixe).
struct CreateFoodUnit: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema("food_units")
            .id()
            .field("name", .sql(raw: "VARCHAR(30)"), .required, .sql(raw: "UNIQUE"))
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("food_units").delete()
    }
}
