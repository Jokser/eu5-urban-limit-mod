-- View template for the EU5 Save Game Parser (python -m eu5save query <file>): queries load it with a
-- "-- views: views.sql" line. `{s}` = a save schema; every view is created as a TEMP view per save, plus a
-- cross-save all_<name> (columns save, save_date added). Nothing is stored in the database.
-- Struct-like fields whose keys grow during the game (institutions, laws, advances) are exposed as rows so that
-- all_<name> can union saves from different years.

-- country id -> tag
CREATE OR REPLACE VIEW {s}.tags AS
SELECT _id AS country_id, value AS tag FROM {s}.countries__tags;

CREATE OR REPLACE VIEW {s}.countries AS
SELECT c._id AS country_id, t.tag, c.country_type, c.type,
       c.capital AS capital_location_id,
       c.great_power_rank, c.great_power,
       c.currency_data.gold AS gold,
       c.last_month_gold_income AS monthly_gold_income,
       c.max_manpower, c.currency_data.manpower AS manpower,
       c.primary_culture AS culture_id, c.primary_religion AS religion_id,
       (SELECT count(*) FROM json_each(to_json(c.researched_advances)) j WHERE j.value::BOOLEAN) AS advances,
       (SELECT count(*) FROM json_each(to_json(c.institutions)) j WHERE j.value::BOOLEAN) AS institutions
FROM {s}.countries__database c
LEFT JOIN {s}.tags t ON t.country_id = c._id;

-- Struct-like fields whose set of keys grows during the game (institutions, laws, advances) are exposed as
-- rows, so the cross-save views can union them.
CREATE OR REPLACE VIEW {s}.country_institutions AS      -- embraced institutions
SELECT c._id AS country_id, j.key AS institution
FROM {s}.countries__database c, json_each(to_json(c.institutions)) j
WHERE j.value::BOOLEAN;

CREATE OR REPLACE VIEW {s}.country_advances AS          -- researched advances
SELECT c._id AS country_id, j.key AS advance
FROM {s}.countries__database c, json_each(to_json(c.researched_advances)) j
WHERE j.value::BOOLEAN;

CREATE OR REPLACE VIEW {s}.country_laws AS              -- current policy of every law group
SELECT c._id AS country_id, j.key AS law, j.value->>'object' AS policy, (j.value->>'date')::DATE AS since
FROM {s}.countries__database c, json_each(to_json(c.government.implemented_laws)) j
WHERE j.value->>'object' IS NOT NULL;

CREATE OR REPLACE VIEW {s}.estates AS
SELECT _id AS estate_id, country AS country_id, estate_type, satisfaction, gold
FROM {s}.estate_manager__database WHERE estate_type IS NOT NULL;

CREATE OR REPLACE VIEW {s}.religions AS
SELECT _id AS religion_id, key AS religion, "group" AS religion_group, language AS liturgical_dialect
FROM {s}.religion_manager__database;

-- language power (1.0 = strongest), from the language_manager section
CREATE OR REPLACE VIEW {s}.language_power AS
SELECT j.key AS language, j.value::DOUBLE AS power
FROM {s}.sections s, json_each(s.data->'power') j
WHERE s.section = 'language_manager';

-- institution presence per location, 0-100 (only locations that have the field: owned land)
CREATE OR REPLACE VIEW {s}.location_institutions AS
SELECT l._id AS location_id, j.key AS institution, j.value::DOUBLE AS presence
FROM {s}.locations__locations l, json_each(to_json(l.institutions)) j;

-- world state of each institution (institution_manager section): active, months since it appeared, origin location
CREATE OR REPLACE VIEW {s}.institutions AS
SELECT j.key AS institution, coalesce((j.value->>'active')::BOOLEAN, false) AS active,
       (j.value->>'months')::INTEGER AS months, (j.value->>'origin')::INTEGER AS origin_location_id
FROM {s}.sections s, json_each(s.data->'institutions') j
WHERE s.section = 'institution_manager';

-- one row per location with its geography (province/area/region from the map definitions)
CREATE OR REPLACE VIEW {s}.locations AS
SELECT l._id AS location_id, n.name,
       l.owner AS owner_id, t.tag AS owner_tag,
       l.rank, l.original_rank,
       l.development, l.control, l.prosperity, l.market_access, l.tax, l.raw_material,
       l.province AS province_id,          -- the owner's administrative province (provinces table)
       g.province, g.area, g.region, g.subcontinent, g.continent,
       l.population.pops AS pop_ids
FROM {s}.locations__locations l
JOIN {s}.location_names n ON n.location_id = l._id
LEFT JOIN {s}.location_geo g ON g.location = n.name
LEFT JOIN {s}.tags t ON t.country_id = l.owner;

-- one row per pop, with its location (pops do not store it; locations list their pop ids)
CREATE OR REPLACE VIEW {s}.pops AS
WITH lp AS (SELECT location_id, unnest(pop_ids) AS pop_id FROM {s}.locations)
SELECT p._id AS pop_id, lp.location_id, p.type, p.estate, p.size, p.literacy,
       p.culture AS culture_id, p.religion AS religion_id, p.satisfaction, p.status
FROM {s}.population__database p
JOIN lp ON lp.pop_id = p._id
WHERE p.type IS NOT NULL;

-- population per location and class (size in thousands, as in the save)
CREATE OR REPLACE VIEW {s}.location_population AS
SELECT location_id,
       sum(size) AS total,
       sum(size) FILTER (type = 'nobles')    AS nobles,
       sum(size) FILTER (type = 'clergy')    AS clergy,
       sum(size) FILTER (type = 'burghers')  AS burghers,
       sum(size) FILTER (type = 'laborers')  AS laborers,
       sum(size) FILTER (type = 'peasants')  AS peasants,
       sum(size) FILTER (type = 'soldiers')  AS soldiers,
       sum(size) FILTER (type = 'slaves')    AS slaves,
       sum(size) FILTER (type = 'tribesmen') AS tribesmen
FROM {s}.pops GROUP BY location_id;

CREATE OR REPLACE VIEW {s}.buildings AS
SELECT b._id AS building_id, b.type, b.level, b.location AS location_id, b.owner AS owner_id,
       b.employed, b.upkeep, b.last_months_profit
FROM {s}.building_manager__database b
WHERE b.type IS NOT NULL;

CREATE OR REPLACE VIEW {s}.provinces AS
SELECT _id AS province_id, capital AS capital_location_id, province_definition, owner AS owner_id
FROM {s}.provinces__database;

-- ongoing constructions; rank upgrades have price = town_upgrade / city_upgrade and `rank` = target rank
CREATE OR REPLACE VIEW {s}.constructions AS
SELECT _id AS construction_id, type, price, rank AS target_rank, country AS country_id,
       location AS location_id, building AS building_id, progress, total
FROM {s}.construction_manager__database;
