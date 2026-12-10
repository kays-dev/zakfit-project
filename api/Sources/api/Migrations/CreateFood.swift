// Table foods (pdm.sql) : aliments (Ciqual, Open Food Facts, aliments personnalisés).

import Fluent
import FluentSQL

struct CreateFood: AsyncMigration {

    func prepare(on database: any Database) async throws {

        try await database.schema(Food.schema)
            .id()
            .field("food_type_id", .uuid, .required)
            .field("user_id", .uuid)
            .field("name", .sql(raw: "VARCHAR(150)"), .required)
            .field("kcal_100g", .sql(raw: "DECIMAL(6,1)"), .required)
            .field("protein_100g", .sql(raw: "DECIMAL(5,1)"), .required)
            .field("carbs_100g", .sql(raw: "DECIMAL(5,1)"), .required)
            .field("fat_100g", .sql(raw: "DECIMAL(5,1)"), .required)
            .field("source", .sql(raw: "VARCHAR(20)"), .required)
            .field("ciqual_code", .sql(raw: "VARCHAR(10)"), .sql(raw: "UNIQUE"))
            .field("barcode", .sql(raw: "VARCHAR(14)"), .sql(raw: "UNIQUE"))
            .field("created_at", .sql(raw: "DATETIME"), .required)
            .field("updated_at", .sql(raw: "DATETIME"), .required)
            .constraint(.sql(raw: "CONSTRAINT fk_foods_food_types FOREIGN KEY (food_type_id) REFERENCES food_types (id)"))
            .constraint(.sql(raw: "CONSTRAINT fk_foods_users FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE"))
            .constraint(.sql(raw: "CONSTRAINT uq_foods_user_id_name UNIQUE (user_id, name)"))
            .constraint(.sql(raw: "CONSTRAINT chk_foods_kcal_100g CHECK (kcal_100g BETWEEN 0 AND 900)"))
            .constraint(.sql(raw: "CONSTRAINT chk_foods_protein_100g CHECK (protein_100g BETWEEN 0 AND 100)"))
            .constraint(.sql(raw: "CONSTRAINT chk_foods_carbs_100g CHECK (carbs_100g BETWEEN 0 AND 100)"))
            .constraint(.sql(raw: "CONSTRAINT chk_foods_fat_100g CHECK (fat_100g BETWEEN 0 AND 100)"))
            .constraint(.sql(raw: "CONSTRAINT chk_foods_macros_total CHECK (protein_100g + carbs_100g + fat_100g <= 100)"))
            .constraint(.sql(raw: "CONSTRAINT chk_foods_source CHECK (source IN ('ciqual', 'open_food_facts', 'custom'))"))
            .constraint(.sql(raw: "CONSTRAINT chk_foods_ciqual_code CHECK ((source = 'ciqual') = (ciqual_code IS NOT NULL))"))
            .constraint(.sql(raw: "CONSTRAINT chk_foods_barcode CHECK ((source = 'open_food_facts') = (barcode IS NOT NULL))"))
            .constraint(.sql(raw: "CONSTRAINT chk_foods_barcode_format CHECK (barcode REGEXP '^[0-9]{8,14}$')"))
            .constraint(.sql(raw: "CONSTRAINT chk_foods_user_id CHECK ((source = 'custom') = (user_id IS NOT NULL))"))
            .create()

    }

    func revert(on database: any Database) async throws {

        try await database.schema(Food.schema).delete()

    }

}
