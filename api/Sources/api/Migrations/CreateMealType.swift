// Table meal_types (pdm.sql) : types de repas (liste fixe).

import Fluent
import FluentSQL

struct CreateMealType: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(MealType.schema)
            .id()
            .field("name", .sql(raw: "VARCHAR(30)"), .required, .sql(raw: "UNIQUE"))
            .field("meal_order", .sql(raw: "TINYINT"), .required, .sql(raw: "UNIQUE"))
            .constraint(.sql(raw: "CONSTRAINT chk_meal_types_meal_order CHECK (meal_order BETWEEN 1 AND 4)"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(MealType.schema).delete()

    }

}
