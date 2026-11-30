# Urban Limit Reworked

A rework of the Steam Workshop mod **Urban limit** by Emperor VI (workshop id 3688963094). The original caps the
number of towns and cities per province; this version keeps the caps, makes them grow with the institutions, adds
geography (climate, water, local resources), and makes a city a place with real burghers.

**Why.** Before game patch 1.4 the AI urbanized almost everything: any populous rural district could become a town
and then a city. Patch 1.4 answered with a blunt AI cap (`NAI: AI_PROVINCE_DEFINITION_MAX_URBANIZATION = 0.2`: at
most one settlement in every map province of up to 5 locations), which stops the spam but also stops real urban
regions from growing. This mod limits WHERE towns and cities can grow (natural factors) and HOW MANY a province holds,
and relaxes the AI cap to 0.6, so the AI can found more towns, but only where they make sense. The result is checked
against historical city counts (de Vries).

## Files
| File | What |
|---|---|
| `in_game/common/location_ranks/00_default.txt` | **GENERATED** from vanilla: town / city / megalopolis `allow` get the province cap, the geography rule and the burgher gates; the town rank loses its +5% max control |
| `in_game/common/town_setups/00_default.txt` | **GENERATED** from vanilla: every starting town template gets an early council hall |
| `in_game/common/goods_demand/special_construction_demands.txt` | **GENERATED** from vanilla: town / city / megalopolis upgrade goods x2 |
| `in_game/common/scripted_triggers/urban_caps_gate1_triggers_FIXED_SCOPE.txt` | province caps (gate 1); trigger names from the original, bodies use the script values below |
| `in_game/common/script_values/urban_limit_caps_values.txt` | caps by province size and the owner's institutions, free slots, burghers in a location |
| `in_game/common/scripted_triggers/urban_geo_triggers.txt` | per-climate geography rules (`urb_town_<climate>`, `urb_city_<climate>`, `location_allows_town_final`, `location_allows_city_final`) |
| `in_game/common/building_types/urb_council_hall.txt` | early / normal / modern council hall (REPLACE_OR_CREATE of vanilla): control comes from the town council |
| `in_game/common/advances/urb_council_unlock.txt` | the early council hall from 1337 (`TRY_INJECT:written_alphabet`) |
| `in_game/common/goods_demand/urb_council_construction.txt` | council hall construction: timber only |
| `loading_screen/common/defines/urban_limit_ai_defines.txt` | AI urbanization limit 0.2 -> 0.6 |
| `main_menu/localization/english/*.yml` | tooltips: caps (from the original), geography rules, burgher gates, council-hall upkeep |
| `main_menu/localization/<language>/` | **GENERATED** copies of the English text for the other 10 game languages |
| `tools/regen_location_ranks.ps1` | writes the three generated game files; `tools/snippets/allow_snippet_<rank>.txt` holds the geography `allow` chains |
| `tools/regen_loc_languages.ps1` | writes the language copies |
| `tools/make_icon.ps1` | draws `.metadata/thumbnail.png` |
| `tools/analysis/` | SQL reports on observer-run saves (EU5 Save Game Parser) |
| `tools/regen_pp_compat.ps1` | local helper for a Prosper or Perish compatibility patch (not published) |

**After every game patch** run `powershell -ExecutionPolicy Bypass -File tools\regen_location_ranks.ps1`. It aborts
without writing if a vanilla anchor is gone. **After every change to the English text** run
`tools\regen_loc_languages.ps1`. All `.txt` / `.yml` files keep a UTF-8 BOM.

## Geography: one rule per climate
- **W (water)** = a river, a harbour of at least 0.25, or a lake shore.
- **any water** = a river, any sea coast, or a lake shore.

| Climate | Town | City |
|---|---|---|
| arctic | not mountains, harbour >= 0.25 | never |
| subpolar | not mountains + W | flatland / plateau / wetlands + (river, harbour >= 0.5 or lake) |
| continental, cold / hot semi-arid | not mountains, or mountains with W | farmland / grassland or W |
| mediterranean, oceanic, subtropical | anywhere | not mountains, or mountains with W |
| arid, cold_arid | any water, or farmland outside mountains | not mountains + (any water or farmland) |
| tropical | not mountains + (any water, farmland / grassland, or plateau / hills without jungle) | not mountains + (any water or farmland / grassland) |

Exceptions on top of the table:
- a **food RGO** (wheat, rice, fruit, millet, legumes, maize, potato) allows a town outside mountains and the arctic;
- a **valuable RGO** (silk, saffron, cotton, gems, silver, gold, incense) allows a town and a city (no city in the arctic);
- a **market center** allows a city (not in the arctic): trade made places like Nuremberg great cities regardless of
  the site.

Wetlands have no separate rule (about 89% already have water; canals are not on the map). Rivers come from
`rivers.png` (palette indices 3-15), coast and lakes from `locations.png` adjacency. The rank-upgrade UI cannot show
nested OR / AND, so each climate rule is ONE `custom_tooltip` line. 36 of the 1067 start towns / cities fail the rules
(accepted: existing ranks are kept).

## Province caps
Settlements = towns + cities + megalopolises; cities = cities + megalopolises. Counted per MAP province
(`province_definition`, all owners together; only owned locations count for the size). Each institution the
location's owner has embraced adds its own bonus, in any order:

| Province size (locations) | 1-3 | 4-5 | 6+ |
|---|---|---|---|
| base (the original's caps) | 1 (1) | 2 (1) | 3 (1) |
| + global_trade (age 4) | - | +1 | +1 |
| + manufactories (age 5) | +1 | second city | second city |
| + industrialization (age 6) | second city | - | +1 |
| all three | 2 (2) | 3 (2) | 5 (2) |

(settlements, cities in brackets)

Historically one city of 10k+ per province was the rule; 2-7 occurred only in Holland, Flanders / Brabant,
Andalusia, Sicily / Apulia and Provence. Cities of 10k+ in Europe grew in the 16th and 18th centuries (154 in 1500,
220 in 1600, 224 in 1700, 364 in 1800), hence the global_trade and manufactories / industrialization steps.

**AI limit.** `AI_PROVINCE_DEFINITION_MAX_URBANIZATION` 0.2 -> 0.6. With 0.2 all 308 European provinces of 4-5
locations had exactly one settlement in a 1550 save, so the caps above were never reached. At 0.6 the AI may go to
3 (4-5 locations), 4 (6), 5-6 (8-10); the caps are the binding limit.

**Known limitation:** `allow` is checked only when an upgrade starts, and an upgrade in progress does not change the
rank yet, so two upgrades started at about the same time in one map province can both pass and exceed the cap by
one. No trigger detects a rank upgrade in progress. Rare; the province is then full.

## Rank gates
- **City:** at least **5,000 burghers** in the location (`urb_location_burghers >= 5`) instead of vanilla's
  `population >= 30`, which counts the whole location - peasants and laborers included - so any populous rural
  district qualified. A burgher building level holds about 0.155 thousand burghers and a town supports about 40-50
  levels, so 5,000 (~32 levels) is reachable for a real market town; 8,000 was reached by only 32 of 687 European
  towns in a test.
- **Megalopolis:** at least **25,000 burghers** instead of `population >= 400`; vanilla's market center, capital and
  independent owner stay. About 153 market centers exist worldwide (94 of them capitals), so the rank stays rare.
- **Upgrade goods** x2 vanilla (town 2/4/2, city 4/8/4, megalopolis 16/32/16 glass / masonry / lumber); the gold
  price is unchanged.

## Town control from the council hall (1.2)
The AI's building utility counts "Utility from increasing average control" (exe debug string), and the vanilla town
rank gives `local_max_control = 0.05` for free, so the AI founded towns for control, many without burghers.
- **Town rank:** `local_max_control = 0.05` removed. City (+10%) and megalopolis (+20%) keep theirs.
- **Early council hall** = the town council: +5% max control (vanilla +2.5%), 100 burghers, built like a marketplace
  (180 days, not `expensive`), timber only, upkeep lumber 0.1 + beeswax 0.02 (vanilla paper + books: ~1,070 halls
  would have taken ~45% of world paper and ~55% of world books output in 1341). Available from 1337.
- **Council hall (age 3) +10%, modern council hall (age 5) +15%** (vanilla +5% / +10%), so a town with its hall has
  vanilla control from age 3 on.
- **Every starting town, city and megalopolis** gets an early council hall through the town templates, so the start
  keeps its control. New towns build their own.
- Production methods are renamed `urb_*_council_hall_maintenance`: an override with the vanilla PM name is rejected
  ("duplicated production method name").
- **Existing saves:** the mod can be added to a running game, but towns there lose the rank control and have no hall
  until one is built (the player builds them; the AI does it on its own, quickly).

## Results (observer run 306bdf22, 1337-1800, Europe)
| Year | 1402 | 1501 | 1550 | 1600 | 1650 | 1700 | 1752 | 1800 |
|---|---|---|---|---|---|---|---|---|
| towns | 455 | 891 | 952 | 998 | 994 | 897 | 834 | 796 |
| cities | 85 | 125 | 170 | 236 | 296 | 434 | 523 | 574 |
| towns under 1,000 burghers | 22% | 12% | 9% | 8% | 10% | 9% | 8% | 7% |
| new towns with a council hall | 71% | 75% | 78% | 79% | 80% | 78% | 78% | 79% |

Historical cities of 10k+ (de Vries 1984, `europop` dataset): 154 (1500), 220 (1600), 224 (1700), 364 (1800).
The game follows history to 1600 (Italy and the north German / Low Countries core almost one to one); after 1650 it
keeps growing while real Europe stagnated, so the late game runs higher. No city has fewer than 2,500 burghers (median
~9,000-10,000); new towns averaged 25,000 people in 1600. Megalopolises in 1800: Constantinople, Naples, Moscow.
Reports: `tools/analysis/towns_europe.sql`, `tools/analysis/cities_vs_history.sql`.

## TODO: named exceptions
Historical cities that the map flags cannot tell from empty desert:
- cities in the 1337 setup that fail the CITY rule: Sijilmasa (also fails town), Timbuktu (also fails town; the Niger
  is not drawn), Al-Ahsa (spring oasis), Turpan (karez), Urgench (the Amu Darya is not drawn);
- future growth: Mecca (town via fruit, never a city), Kerman and Qazvin (town yes, city no), Kashan (neither).
- Left out on purpose: the Sahel towns (Walata, Koumbi Saleh, Njimi), Karakorum, the Chinese loess "mountain" towns,
  Leh, Kalyan / Kanchipuram / Mani.
Possible methods: a `location_key` list, or a location flag / modifier set on game start for the listed keys.

## Version history
- v1 (2026-08) / v2 (2026-11-19): water / highland model, then per-climate rules with food / valuable RGO exceptions;
  `location_ranks` generated from vanilla; one tooltip line per climate rule.
- 1.0 (2026-11-22): standalone mod **Urban Limit Reworked**.
- 1.1 (2026-11-24): caps grow with global_trade / manufactories / industrialization; city gate 5,000 burghers; market
  centers may become cities; upgrade goods x2 vanilla (was x3-x4). 1.1.1: caps per map province, not per owner's
  province. 1.1.2: AI urbanization limit 0.6. 1.1.3: unowned locations ignored. 1.1.4: megalopolis gate 25,000
  burghers.
- 1.2.0 (2026-11-26): control from the council hall instead of the town rank; starting halls via town templates.
- 1.2.1 (2026-11-29): English text copied to the other game languages.
- 1.2.2 (2026-11-30): upgrade goods generated from vanilla (was a hand-kept copy of the vanilla file); unused original
  counters (`urban_caps_script_values_v2.txt`) and the reference copies in `tools/history/` removed.

## Credits
The province caps, their tooltips and the original idea come from **Urban limit** by **Emperor VI**, part of his
Total Realism Mod (Steam Workshop id 3688963094). Historical data: J. de Vries, *European Urbanization 1500-1800*
(1984), via the `europop` dataset.
