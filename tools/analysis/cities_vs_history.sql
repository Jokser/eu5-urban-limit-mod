-- views: views.sql
-- Game towns/cities vs de Vries (historical towns of 10,000+), per save, for the regions de Vries covers.
-- Historical data: de Vries, European Urbanization 1500-1800 (towns that reached 10,000), read from europop.csv
-- (city,region,year,population in thousands; NA = unknown) and europop_aliases.csv (europop_name,game_name) in
-- $EU5_REFDATA, default C:/Users/user/Documents/EU5_reference_data. The data is NOT in this repository (this folder
-- ships with the mod; licence of the dataset unknown).
-- A save is compared with the nearest de Vries year (1500..1800 by 50); saves before 1475 are skipped.
-- Burghers and populations in thousands.

CREATE OR REPLACE TEMP TABLE europop AS
SELECT city,
       regexp_replace(lower(city), '[^a-z0-9]', '_', 'g') AS norm,
       region AS hist_region,
       year::INTEGER AS year,
       TRY_CAST(population AS DOUBLE) AS population_k      -- NULL where the source says NA
FROM read_csv('{env:EU5_REFDATA|C:/Users/user/Documents/EU5_reference_data}/europop.csv', header = true, all_varchar = true);

CREATE OR REPLACE TEMP TABLE europop_aliases AS
SELECT europop_name AS norm, game_name FROM read_csv('{env:EU5_REFDATA|C:/Users/user/Documents/EU5_reference_data}/europop_aliases.csv', header = true, all_varchar = true);

-- de Vries city -> game location name (alias if there is one, else the normalised name)
CREATE OR REPLACE TEMP VIEW europop_cities AS
SELECT e.*, coalesce(a.game_name, e.norm) AS location_name
FROM europop e LEFT JOIN europop_aliases a USING (norm);

-- Comparison groups: de Vries regions and game regions mapped to the same group (approximate: the game's
-- German regions include the Low Countries, Switzerland, Austria and Bohemia; de Vries covers Poland only in
-- part, so it is left out)
CREATE OR REPLACE TEMP TABLE europop_groups AS
SELECT * FROM (VALUES
    ('England and Wales', 'Britain'), ('Scotland', 'Britain'), ('Ireland', 'Ireland'), ('France', 'France'),
    ('Spain', 'Iberia'), ('Portugal', 'Iberia'),
    ('Northern Italy', 'Italy'), ('Central Italy', 'Italy'), ('Southern Italy', 'Italy'),
    ('Germany', 'German lands'), ('Belgium', 'German lands'), ('The Netherlands', 'German lands'),
    ('Switzerland', 'German lands'), ('Austria and Czechoslovakia', 'German lands'),
    ('Scandinavia', 'Scandinavia')) t(hist_region, grp);

CREATE OR REPLACE TEMP TABLE game_region_groups AS
SELECT * FROM (VALUES
    ('great_britain_region', 'Britain'), ('ireland_region', 'Ireland'), ('france_region', 'France'),
    ('iberia_region', 'Iberia'), ('italy_region', 'Italy'),
    ('north_german_region', 'German lands'), ('south_german_region', 'German lands'),
    ('scandinavian_region', 'Scandinavia')) t(region, grp);

CREATE OR REPLACE TEMP VIEW save_year AS
SELECT schema_name AS save, save_date, (round(year(save_date) / 50) * 50)::INTEGER AS hist_year
FROM main.saves WHERE year(save_date) >= 1475;

CREATE OR REPLACE TEMP VIEW game AS
SELECT l.save, s.hist_year, g.grp, l.name, l.rank, coalesce(p.burghers, 0) AS burghers, coalesce(p.total, 0) AS pop
FROM all_locations l
JOIN save_year s USING (save)
JOIN game_region_groups g ON g.region = l.region
LEFT JOIN all_location_population p USING (save, location_id)
WHERE l.owner_id IS NOT NULL;

CREATE OR REPLACE TEMP VIEW hist AS
SELECT e.year AS hist_year, g.grp, e.location_name, e.population_k
FROM europop_cities e JOIN europop_groups g USING (hist_region)
WHERE e.population_k >= 10;

-- counts per group: game cities (incl. megalopolis) and towns vs historical 10k+ towns
CREATE OR REPLACE TEMP VIEW by_group AS
SELECT s.save_date, s.hist_year, grp,
       (SELECT count(*) FROM hist h WHERE h.hist_year = s.hist_year AND h.grp = x.grp) AS hist_10k,
       count(*) FILTER (rank IN ('city', 'megalopolis')) AS game_cities,
       count(*) FILTER (rank = 'town') AS game_towns,
       count(*) FILTER (rank IN ('city', 'megalopolis', 'town') AND burghers >= 10) AS game_urban_10k_burghers
FROM game x JOIN save_year s USING (save, hist_year)
GROUP BY ALL;

-- what the historical 10k+ towns are in the game
CREATE OR REPLACE TEMP VIEW hist_rank AS
SELECT s.save_date, h.hist_year,
       count(*) AS hist_10k,
       count(*) FILTER (g.rank IN ('city', 'megalopolis')) AS are_city,
       count(*) FILTER (g.rank = 'town') AS are_town,
       count(*) FILTER (g.rank = 'rural_settlement') AS are_rural,
       count(*) FILTER (g.name IS NULL) AS not_matched,
       round(median(g.burghers), 1) AS median_burghers,
       round(median(h.population_k), 1) AS median_hist_pop
FROM hist h
JOIN save_year s USING (hist_year)
LEFT JOIN game g ON g.save = s.save AND g.name = h.location_name
GROUP BY ALL;

-- result 1: per group and year
SELECT * FROM by_group ORDER BY grp, save_date;

-- result 2: the historical 10k+ towns in the game
SELECT * FROM hist_rank ORDER BY save_date;
