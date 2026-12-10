import Fluent
import FluentSQL

/// Table meals (pdm.sql) : repas.
struct CreateMeal: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema("meals")
            .id()
            .field("user_id", .uuid, .required)
            .field("meal_type_id", .uuid, .required)
            .field("date", .sql(raw: "DATETIME"), .required)
            .field("created_at", .sql(raw: "DATETIME"), .required)
            .field("updated_at", .sql(raw: "DATETIME"), .required)
            .constraint(.sql(raw: "CONSTRAINT fk_meals_users FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE"))
            .constraint(.sql(raw: "CONSTRAINT fk_meals_meal_types FOREIGN KEY (meal_type_id) REFERENCES meal_types (id)"))
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("meals").delete()
    }
}
