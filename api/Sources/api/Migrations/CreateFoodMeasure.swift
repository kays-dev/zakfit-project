// Table food_measures (pdm.sql) : unités prévues pour chaque aliment, avec leur poids.

import Fluent
import FluentSQL

struct CreateFoodMeasure: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(FoodMeasure.schema)
            .id()
            .field("food_id", .uuid, .required)
            .field("food_unit_id", .uuid, .required)
            .field("grams_per_unit", .sql(raw: "DECIMAL(6,1)"), .required)
            .constraint(.sql(raw: "CONSTRAINT fk_food_measures_foods FOREIGN KEY (food_id) REFERENCES foods (id) ON DELETE CASCADE"))
            .constraint(.sql(raw: "CONSTRAINT fk_food_measures_food_units FOREIGN KEY (food_unit_id) REFERENCES food_units (id)"))
            .constraint(.sql(raw: "CONSTRAINT uq_food_measures_food_id_food_unit_id UNIQUE (food_id, food_unit_id)"))
            .constraint(.sql(raw: "CONSTRAINT chk_food_measures_grams_per_unit CHECK (grams_per_unit > 0)"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(FoodMeasure.schema).delete()

    }

}
