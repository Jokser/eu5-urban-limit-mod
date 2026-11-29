-- views: views.sql
-- Towns and cities in Europe (Urban Limit Reworked checks), for every loaded save.
-- "new" = founded during the game (original_rank = rural_settlement); burghers in thousands.
WITH loc AS (
    SELECT l.save, l.save_date, l.location_id, l.rank, l.original_rank,
           coalesce(p.burghers, 0) AS burghers,
           EXISTS (SELECT 1 FROM all_buildings b
                   WHERE b.save = l.save AND b.location_id = l.location_id
                     AND b.type IN ('early_council_hall', 'council_hall', 'modern_council_hall')) AS has_hall
    FROM all_locations l
    LEFT JOIN all_location_population p ON p.save = l.save AND p.location_id = l.location_id
    WHERE l.continent = 'europe' AND l.owner_id IS NOT NULL
)
SELECT save, save_date,
       count(*) FILTER (rank = 'town')                                                AS towns,
       count(*) FILTER (rank = 'town' AND burghers < 1)                               AS towns_lt_1k,
       round(100 * towns_lt_1k / towns)                                               AS towns_lt_1k_pct,
       count(*) FILTER (rank = 'town' AND original_rank = 'rural_settlement')         AS new_towns,
       count(*) FILTER (rank = 'town' AND original_rank = 'rural_settlement' AND burghers < 1) AS new_towns_lt_1k,
       count(*) FILTER (rank = 'town' AND original_rank = 'rural_settlement' AND has_hall)     AS new_towns_hall,
       round(100 * new_towns_hall / nullif(new_towns, 0))                             AS new_towns_hall_pct,
       count(*) FILTER (rank = 'city')                                                AS cities,
       count(*) FILTER (rank = 'city' AND original_rank <> 'city')                    AS new_cities,
       count(*) FILTER (rank = 'city' AND has_hall)                                   AS cities_hall,
       count(*) FILTER (rank = 'megalopolis')                                         AS megalopolis
FROM loc
GROUP BY ALL
ORDER BY save_date, save;
