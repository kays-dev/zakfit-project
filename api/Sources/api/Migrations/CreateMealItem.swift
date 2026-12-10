// Table meal_items (pdm.sql) : contenu des repas, clé composée (repas, mesure).

import Fluent
import FluentSQL

struct CreateMealItem: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(MealItem.schema)
            .field("meal_id", .uuid, .required)
            .field("food_measure_id", .uuid, .required)
            .field("quantity", .sql(raw: "DECIMAL(6,1)"), .required)
            .compositeIdentifier(over: "meal_id", "food_measure_id")
            .constraint(.sql(raw: "CONSTRAINT fk_meal_items_meals FOREIGN KEY (meal_id) REFERENCES meals (id) ON DELETE CASCADE"))
            .constraint(.sql(raw: "CONSTRAINT fk_meal_items_food_measures FOREIGN KEY (food_measure_id) REFERENCES food_measures (id)"))
            .constraint(.sql(raw: "CONSTRAINT chk_meal_items_quantity CHECK (quantity > 0)"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(MealItem.schema).delete()

    }

}
