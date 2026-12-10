// Table activities (pdm.sql) : séances d'activité.

import Fluent
import FluentSQL

struct CreateActivity: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(Activity.schema)
            .id()
            .field("user_id", .uuid, .required)
            .field("activity_type_id", .uuid, .required)
            .field("performed_at", .sql(raw: "DATETIME"), .required)
            .field("duration_min", .sql(raw: "SMALLINT"), .required)
            .field("burned_calories", .sql(raw: "SMALLINT"))
            .field("created_at", .sql(raw: "DATETIME"), .required)
            .field("updated_at", .sql(raw: "DATETIME"), .required)
            .constraint(.sql(raw: "CONSTRAINT fk_activities_users FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE"))
            .constraint(.sql(raw: "CONSTRAINT fk_activities_activity_types FOREIGN KEY (activity_type_id) REFERENCES activity_types (id)"))
            .constraint(.sql(raw: "CONSTRAINT chk_activities_duration_min CHECK (duration_min BETWEEN 1 AND 1440)"))
            .constraint(.sql(raw: "CONSTRAINT chk_activities_burned_calories CHECK (burned_calories BETWEEN 0 AND 5000)"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(Activity.schema).delete()

    }

}
