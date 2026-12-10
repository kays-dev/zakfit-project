// Table weigh_ins (pdm.sql) : pesées.

import Fluent
import FluentSQL

struct CreateWeighIn: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(WeighIn.schema)
            .id()
            .field("user_id", .uuid, .required)
            .field("weight_kg", .sql(raw: "DECIMAL(5,1)"), .required)
            .field("weighed_at", .sql(raw: "DATETIME"), .required)
            .field("created_at", .sql(raw: "DATETIME"), .required)
            .field("updated_at", .sql(raw: "DATETIME"), .required)
            .constraint(.sql(raw: "CONSTRAINT fk_weigh_ins_users FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE"))
            .constraint(.sql(raw: "CONSTRAINT chk_weigh_ins_weight_kg CHECK (weight_kg BETWEEN 30.0 AND 300.0)"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(WeighIn.schema).delete()

    }

}
