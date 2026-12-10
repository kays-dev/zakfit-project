// Table food_units (pdm.sql) : unités de quantité (liste fixe).

import Fluent
import FluentSQL

struct CreateFoodUnit: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(FoodUnit.schema)
            .id()
            .field("name", .sql(raw: "VARCHAR(30)"), .required, .sql(raw: "UNIQUE"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(FoodUnit.schema).delete()

    }

}
