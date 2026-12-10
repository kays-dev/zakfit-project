// Table activity_types (pdm.sql) : types d'activité (liste fixe).

import Fluent
import FluentSQL

struct CreateActivityType: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(ActivityType.schema)
            .id()
            .field("name", .sql(raw: "VARCHAR(50)"), .required, .sql(raw: "UNIQUE"))
            .field("met", .sql(raw: "DECIMAL(4,1)"))
            .constraint(.sql(raw: "CONSTRAINT chk_activity_types_met CHECK (met BETWEEN 1.0 AND 20.0)"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(ActivityType.schema).delete()

    }

}
