-- ZakFit — Script de création de la base
-- SGBD : MariaDB 10.4
-- Source : docs/modeling/pdm.sql
-- Date : 07/12/2026

CREATE DATABASE IF NOT EXISTS zakfit
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE zakfit;

SET time_zone = '+00:00';

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS activities;
DROP TABLE IF EXISTS activity_types;
DROP TABLE IF EXISTS meal_items;
DROP TABLE IF EXISTS food_measures;
DROP TABLE IF EXISTS foods;
DROP TABLE IF EXISTS food_units;
DROP TABLE IF EXISTS food_types;
DROP TABLE IF EXISTS meals;
DROP TABLE IF EXISTS meal_types;
DROP TABLE IF EXISTS weigh_ins;
DROP TABLE IF EXISTS goals;
DROP TABLE IF EXISTS users;
SET FOREIGN_KEY_CHECKS = 1;


-- ---------------------------------------------------------------------------
-- users : utilisateurs de l'app
-- ---------------------------------------------------------------------------
CREATE TABLE users (
    id                   VARBINARY(16)  NOT NULL PRIMARY KEY,
    first_name           VARCHAR(50)    NOT NULL,
    last_name            VARCHAR(50)    NOT NULL,
    email                VARCHAR(255)   NOT NULL UNIQUE,
    password_hash        VARCHAR(255)   NOT NULL,
    birth_date           DATE,
    gender               VARCHAR(12)    NOT NULL DEFAULT 'unspecified',
    height_cm            SMALLINT,
    activity_level       VARCHAR(20),
    health_goal          VARCHAR(20),
    dietary_restriction  VARCHAR(20)    NOT NULL DEFAULT 'no_restriction',
    nutrition_plan       VARCHAR(20),
    created_at           DATETIME       NOT NULL,
    updated_at           DATETIME       NOT NULL,
    CONSTRAINT chk_users_gender CHECK (gender IN ('female', 'male', 'unspecified')),
    CONSTRAINT chk_users_height_cm CHECK (height_cm BETWEEN 100 AND 250),
    CONSTRAINT chk_users_activity_level CHECK (activity_level IN ('sedentary', 'light', 'moderate', 'active', 'very_active')),
    CONSTRAINT chk_users_health_goal CHECK (health_goal IN ('lose', 'maintain', 'gain')),
    CONSTRAINT chk_users_dietary_restriction CHECK (dietary_restriction IN ('no_restriction', 'vegetarian', 'vegan', 'pescatarian', 'gluten_free', 'lactose_free')),
    CONSTRAINT chk_users_nutrition_plan CHECK (nutrition_plan IN ('high_protein', 'low_carb', 'keto', 'low_fat', 'mediterranean', 'paleo'))
);


-- ---------------------------------------------------------------------------
-- goals : objectifs, une ligne par période
-- ---------------------------------------------------------------------------
CREATE TABLE goals (
    id                      VARBINARY(16)  NOT NULL PRIMARY KEY,
    user_id                 VARBINARY(16)  NOT NULL,
    start_date              DATE           NOT NULL,
    calorie_mode            VARCHAR(10)    NOT NULL DEFAULT 'manual',
    daily_calories          SMALLINT       NOT NULL,
    protein_g               SMALLINT,
    carbs_g                 SMALLINT,
    fat_g                   SMALLINT,
    weekly_sessions         TINYINT,
    weekly_burned_calories  SMALLINT,
    weekly_active_minutes   SMALLINT,
    target_weight_kg        DECIMAL(5,1),
    target_date             DATE,
    created_at              DATETIME       NOT NULL,
    updated_at              DATETIME       NOT NULL,
    CONSTRAINT fk_goals_users FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE,
    CONSTRAINT uq_goals_user_id_start_date UNIQUE (user_id, start_date),
    CONSTRAINT chk_goals_calorie_mode CHECK (calorie_mode IN ('manual', 'auto')),
    CONSTRAINT chk_goals_daily_calories CHECK (daily_calories BETWEEN 800 AND 6000),
    CONSTRAINT chk_goals_protein_g CHECK (protein_g BETWEEN 0 AND 1000),
    CONSTRAINT chk_goals_carbs_g CHECK (carbs_g BETWEEN 0 AND 1000),
    CONSTRAINT chk_goals_fat_g CHECK (fat_g BETWEEN 0 AND 1000),
    CONSTRAINT chk_goals_weekly_sessions CHECK (weekly_sessions BETWEEN 0 AND 21),
    CONSTRAINT chk_goals_weekly_burned_calories CHECK (weekly_burned_calories BETWEEN 0 AND 20000),
    CONSTRAINT chk_goals_weekly_active_minutes CHECK (weekly_active_minutes BETWEEN 0 AND 10080),
    CONSTRAINT chk_goals_target_weight_kg CHECK (target_weight_kg BETWEEN 30.0 AND 300.0),
    CONSTRAINT chk_goals_target_date CHECK (target_date > start_date)
);


-- ---------------------------------------------------------------------------
-- weigh_ins : pesées
-- ---------------------------------------------------------------------------
CREATE TABLE weigh_ins (
    id          VARBINARY(16)  NOT NULL PRIMARY KEY,
    user_id     VARBINARY(16)  NOT NULL,
    weight_kg   DECIMAL(5,1)   NOT NULL,
    weighed_at  DATETIME       NOT NULL,
    created_at  DATETIME       NOT NULL,
    updated_at  DATETIME       NOT NULL,
    CONSTRAINT fk_weigh_ins_users FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE,
    CONSTRAINT chk_weigh_ins_weight_kg CHECK (weight_kg BETWEEN 30.0 AND 300.0)
);


-- ---------------------------------------------------------------------------
-- meal_types : types de repas (liste fixe)
-- ---------------------------------------------------------------------------
CREATE TABLE meal_types (
    id          VARBINARY(16)  NOT NULL PRIMARY KEY,
    name        VARCHAR(30)    NOT NULL UNIQUE,
    meal_order  TINYINT        NOT NULL UNIQUE,
    CONSTRAINT chk_meal_types_meal_order CHECK (meal_order BETWEEN 1 AND 4)
);


-- ---------------------------------------------------------------------------
-- meals : repas
-- ---------------------------------------------------------------------------
CREATE TABLE meals (
    id            VARBINARY(16)  NOT NULL PRIMARY KEY,
    user_id       VARBINARY(16)  NOT NULL,
    meal_type_id  VARBINARY(16)  NOT NULL,
    date          DATETIME       NOT NULL,
    created_at    DATETIME       NOT NULL,
    updated_at    DATETIME       NOT NULL,
    CONSTRAINT fk_meals_users FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE,
    CONSTRAINT fk_meals_meal_types FOREIGN KEY (meal_type_id) REFERENCES meal_types (id)
);


-- ---------------------------------------------------------------------------
-- food_types : familles d'aliments (liste fixe)
-- ---------------------------------------------------------------------------
CREATE TABLE food_types (
    id    VARBINARY(16)  NOT NULL PRIMARY KEY,
    name  VARCHAR(50)    NOT NULL UNIQUE
);


-- ---------------------------------------------------------------------------
-- food_units : unités de quantité (liste fixe)
-- ---------------------------------------------------------------------------
CREATE TABLE food_units (
    id    VARBINARY(16)  NOT NULL PRIMARY KEY,
    name  VARCHAR(30)    NOT NULL UNIQUE
);


-- ---------------------------------------------------------------------------
-- foods : aliments (Ciqual, Open Food Facts, aliments personnalisés)
-- ---------------------------------------------------------------------------
CREATE TABLE foods (
    id            VARBINARY(16)  NOT NULL PRIMARY KEY,
    food_type_id  VARBINARY(16)  NOT NULL,
    user_id       VARBINARY(16),
    name          VARCHAR(150)   NOT NULL,
    kcal_100g     DECIMAL(6,1)   NOT NULL,
    protein_100g  DECIMAL(5,1)   NOT NULL,
    carbs_100g    DECIMAL(5,1)   NOT NULL,
    fat_100g      DECIMAL(5,1)   NOT NULL,
    source        VARCHAR(20)    NOT NULL,
    ciqual_code   VARCHAR(10)    UNIQUE,
    barcode       VARCHAR(14)    UNIQUE,
    created_at    DATETIME       NOT NULL,
    updated_at    DATETIME       NOT NULL,
    CONSTRAINT fk_foods_food_types FOREIGN KEY (food_type_id) REFERENCES food_types (id),
    CONSTRAINT fk_foods_users FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE,
    CONSTRAINT uq_foods_user_id_name UNIQUE (user_id, name),
    CONSTRAINT chk_foods_kcal_100g CHECK (kcal_100g BETWEEN 0 AND 900),
    CONSTRAINT chk_foods_protein_100g CHECK (protein_100g BETWEEN 0 AND 100),
    CONSTRAINT chk_foods_carbs_100g CHECK (carbs_100g BETWEEN 0 AND 100),
    CONSTRAINT chk_foods_fat_100g CHECK (fat_100g BETWEEN 0 AND 100),
    CONSTRAINT chk_foods_macros_total CHECK (protein_100g + carbs_100g + fat_100g <= 100),
    CONSTRAINT chk_foods_source CHECK (source IN ('ciqual', 'open_food_facts', 'custom')),
    CONSTRAINT chk_foods_ciqual_code CHECK ((source = 'ciqual') = (ciqual_code IS NOT NULL)),
    CONSTRAINT chk_foods_barcode CHECK ((source = 'open_food_facts') = (barcode IS NOT NULL)),
    CONSTRAINT chk_foods_barcode_format CHECK (barcode REGEXP '^[0-9]{8,14}$'),
    CONSTRAINT chk_foods_user_id CHECK ((source = 'custom') = (user_id IS NOT NULL))
);


-- ---------------------------------------------------------------------------
-- food_measures : unités prévues pour chaque aliment, avec leur poids
-- ---------------------------------------------------------------------------
CREATE TABLE food_measures (
    id              VARBINARY(16)  NOT NULL PRIMARY KEY,
    food_id         VARBINARY(16)  NOT NULL,
    food_unit_id    VARBINARY(16)  NOT NULL,
    grams_per_unit  DECIMAL(6,1)   NOT NULL,
    CONSTRAINT fk_food_measures_foods FOREIGN KEY (food_id) REFERENCES foods (id)
        ON DELETE CASCADE,
    CONSTRAINT fk_food_measures_food_units FOREIGN KEY (food_unit_id) REFERENCES food_units (id),
    CONSTRAINT uq_food_measures_food_id_food_unit_id UNIQUE (food_id, food_unit_id),
    CONSTRAINT chk_food_measures_grams_per_unit CHECK (grams_per_unit > 0)
);


-- ---------------------------------------------------------------------------
-- meal_items : contenu des repas (une mesure d'aliment et sa quantité)
-- ---------------------------------------------------------------------------
CREATE TABLE meal_items (
    meal_id          VARBINARY(16)  NOT NULL,
    food_measure_id  VARBINARY(16)  NOT NULL,
    quantity         DECIMAL(6,1)   NOT NULL,
    PRIMARY KEY (meal_id, food_measure_id),
    CONSTRAINT fk_meal_items_meals FOREIGN KEY (meal_id) REFERENCES meals (id)
        ON DELETE CASCADE,
    CONSTRAINT fk_meal_items_food_measures FOREIGN KEY (food_measure_id) REFERENCES food_measures (id),
    CONSTRAINT chk_meal_items_quantity CHECK (quantity > 0)
);


-- ---------------------------------------------------------------------------
-- activity_types : types d'activité (liste fixe)
-- ---------------------------------------------------------------------------
CREATE TABLE activity_types (
    id    VARBINARY(16)  NOT NULL PRIMARY KEY,
    name  VARCHAR(50)    NOT NULL UNIQUE,
    met   DECIMAL(4,1),
    CONSTRAINT chk_activity_types_met CHECK (met BETWEEN 1.0 AND 20.0)
);


-- ---------------------------------------------------------------------------
-- activities : séances d'activité
-- ---------------------------------------------------------------------------
CREATE TABLE activities (
    id                VARBINARY(16)  NOT NULL PRIMARY KEY,
    user_id           VARBINARY(16)  NOT NULL,
    activity_type_id  VARBINARY(16)  NOT NULL,
    performed_at      DATETIME       NOT NULL,
    duration_min      SMALLINT       NOT NULL,
    burned_calories   SMALLINT,
    created_at        DATETIME       NOT NULL,
    updated_at        DATETIME       NOT NULL,
    CONSTRAINT fk_activities_users FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE,
    CONSTRAINT fk_activities_activity_types FOREIGN KEY (activity_type_id) REFERENCES activity_types (id),
    CONSTRAINT chk_activities_duration_min CHECK (duration_min BETWEEN 1 AND 1440),
    CONSTRAINT chk_activities_burned_calories CHECK (burned_calories BETWEEN 0 AND 5000)
);
