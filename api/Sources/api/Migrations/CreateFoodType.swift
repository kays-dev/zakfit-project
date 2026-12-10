// Table food_types (pdm.sql) : familles d'aliments (liste fixe).

import Fluent
import FluentSQL

struct CreateFoodType: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(FoodType.schema)
            .id()
            .field("name", .sql(raw: "VARCHAR(50)"), .required, .sql(raw: "UNIQUE"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(FoodType.schema).delete()

    }

}
