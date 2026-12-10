// Table goals (pdm.sql) : objectifs, une ligne par période.

import Fluent
import FluentSQL

struct CreateGoal: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(Goal.schema)
            .id()
            .field("user_id", .uuid, .required)
            .field("start_date", .date, .required)
            .field("calorie_mode", .sql(raw: "VARCHAR(10)"), .required, .sql(raw: "DEFAULT 'manual'"))
            .field("daily_calories", .sql(raw: "SMALLINT"), .required)
            .field("protein_g", .sql(raw: "SMALLINT"))
            .field("carbs_g", .sql(raw: "SMALLINT"))
            .field("fat_g", .sql(raw: "SMALLINT"))
            .field("weekly_sessions", .sql(raw: "TINYINT"))
            .field("weekly_burned_calories", .sql(raw: "SMALLINT"))
            .field("weekly_active_minutes", .sql(raw: "SMALLINT"))
            .field("target_weight_kg", .sql(raw: "DECIMAL(5,1)"))
            .field("target_date", .date)
            .field("created_at", .sql(raw: "DATETIME"), .required)
            .field("updated_at", .sql(raw: "DATETIME"), .required)
            .constraint(.sql(raw: "CONSTRAINT fk_goals_users FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE"))
            .constraint(.sql(raw: "CONSTRAINT uq_goals_user_id_start_date UNIQUE (user_id, start_date)"))
            .constraint(.sql(raw: "CONSTRAINT chk_goals_calorie_mode CHECK (calorie_mode IN ('manual', 'auto'))"))
            .constraint(.sql(raw: "CONSTRAINT chk_goals_daily_calories CHECK (daily_calories BETWEEN 800 AND 6000)"))
            .constraint(.sql(raw: "CONSTRAINT chk_goals_protein_g CHECK (protein_g BETWEEN 0 AND 1000)"))
            .constraint(.sql(raw: "CONSTRAINT chk_goals_carbs_g CHECK (carbs_g BETWEEN 0 AND 1000)"))
            .constraint(.sql(raw: "CONSTRAINT chk_goals_fat_g CHECK (fat_g BETWEEN 0 AND 1000)"))
            .constraint(.sql(raw: "CONSTRAINT chk_goals_weekly_sessions CHECK (weekly_sessions BETWEEN 0 AND 21)"))
            .constraint(.sql(raw: "CONSTRAINT chk_goals_weekly_burned_calories CHECK (weekly_burned_calories BETWEEN 0 AND 20000)"))
            .constraint(.sql(raw: "CONSTRAINT chk_goals_weekly_active_minutes CHECK (weekly_active_minutes BETWEEN 0 AND 10080)"))
            .constraint(.sql(raw: "CONSTRAINT chk_goals_target_weight_kg CHECK (target_weight_kg BETWEEN 30.0 AND 300.0)"))
            .constraint(.sql(raw: "CONSTRAINT chk_goals_target_date CHECK (target_date > start_date)"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(Goal.schema).delete()

    }

}
