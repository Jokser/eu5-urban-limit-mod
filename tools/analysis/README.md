# Observer-run analysis (save parsing)

SQL reports for tuning the mod. They run on a DuckDB database built by the separate **EU5 Save Game Parser**
(Python + DuckDB): each save is loaded once (~1 minute), then every report runs in seconds across all loaded saves.
These files are not part of the mod's gameplay.

```
cd "<EU5 Save Game Parser>"
python -m eu5save --db eu5.duckdb import "<save games>\SP_Observer_*_<playthrough id>-*.eu5"
python -m eu5save --db eu5.duckdb query "<this folder>\towns_europe.sql"
```

| file | what |
|---|---|
| `towns_europe.sql` | towns and cities in Europe per save: counts, new ones, towns under 1,000 burghers, council halls |
| `cities_vs_history.sql` | game cities vs de Vries' historical towns of 10,000+, per region group and per historical town |
| `views.sql` | view template the queries load (`-- views: views.sql`): locations with geography, population by class, buildings, ... |

Europe = `continent = 'europe'` in the map's `definitions.txt`.

**Historical data** for `cities_vs_history.sql` (de Vries, *European Urbanization 1500-1800*: towns that reached
10,000) is read from `europop.csv` (`city,region,year,population` in thousands, `NA` = unknown) and
`europop_aliases.csv` (`europop_name,game_name`, for names that differ from the game's) in the folder given by the
environment variable `EU5_REFDATA` (default `C:/Users/user/Documents/EU5_reference_data`). The data is not in this
folder on purpose: the folder ships with the mod, and the dataset's licence is unknown.
