// Table users (pdm.sql) : utilisateurs de l'app.

import Fluent
import FluentSQL

struct CreateUser: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(User.schema)
            .id()
            .field("first_name", .sql(raw: "VARCHAR(50)"), .required)
            .field("last_name", .sql(raw: "VARCHAR(50)"), .required)
            .field("email", .sql(raw: "VARCHAR(255)"), .required, .sql(raw: "UNIQUE"))
            .field("password_hash", .sql(raw: "VARCHAR(255)"), .required)
            .field("birth_date", .date)
            .field("gender", .sql(raw: "VARCHAR(12)"), .required, .sql(raw: "DEFAULT 'unspecified'"))
            .field("height_cm", .sql(raw: "SMALLINT"))
            .field("activity_level", .sql(raw: "VARCHAR(20)"))
            .field("health_goal", .sql(raw: "VARCHAR(20)"))
            .field("dietary_restriction", .sql(raw: "VARCHAR(20)"), .required, .sql(raw: "DEFAULT 'no_restriction'"))
            .field("nutrition_plan", .sql(raw: "VARCHAR(20)"))
            .field("created_at", .sql(raw: "DATETIME"), .required)
            .field("updated_at", .sql(raw: "DATETIME"), .required)
            .constraint(.sql(raw: "CONSTRAINT chk_users_gender CHECK (gender IN ('female', 'male', 'unspecified'))"))
            .constraint(.sql(raw: "CONSTRAINT chk_users_height_cm CHECK (height_cm BETWEEN 100 AND 250)"))
            .constraint(.sql(raw: "CONSTRAINT chk_users_activity_level CHECK (activity_level IN ('sedentary', 'light', 'moderate', 'active', 'very_active'))"))
            .constraint(.sql(raw: "CONSTRAINT chk_users_health_goal CHECK (health_goal IN ('lose', 'maintain', 'gain'))"))
            .constraint(.sql(raw: "CONSTRAINT chk_users_dietary_restriction CHECK (dietary_restriction IN ('no_restriction', 'vegetarian', 'vegan', 'pescatarian', 'gluten_free', 'lactose_free'))"))
            .constraint(.sql(raw: "CONSTRAINT chk_users_nutrition_plan CHECK (nutrition_plan IN ('high_protein', 'low_carb', 'keto', 'low_fat', 'mediterranean', 'paleo'))"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(User.schema).delete()

    }

}
