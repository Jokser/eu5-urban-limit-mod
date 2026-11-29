# Urban Limit Reworked

A rework of the Steam Workshop mod **Urban limit** (workshop id 3688963094). The original caps the number of towns and
cities per province; this version keeps the caps and adds geography: where a town or city may grow depends on the
location's climate, water access and local resources.

## Files
| File | What |
|---|---|
| `in_game/common/scripted_triggers/urban_caps_gate1_triggers_FIXED_SCOPE.txt` | the per-province caps (gate 1); trigger names from the original, bodies rewritten in v1.1 to use the script values below |
| `in_game/common/script_values/urban_limit_caps_values.txt` | **ours** (v1.1): caps by province size and the owner's institutions, free slots, burghers in a location |
| `in_game/common/script_values/urban_caps_script_values_v2.txt` | from the original: town / city counters (unused since v1.1) |
| `in_game/common/goods_demand/special_construction_demands.txt` | from the original |
| `main_menu/localization/english/urban_caps_l_english.yml` | from the original: cap tooltips |
| `in_game/common/scripted_triggers/urban_geo_triggers.txt` | **ours**: the per-climate geography rules (`urb_town_<climate>`, `urb_city_<climate>`, `location_allows_town_final`, `location_allows_city_final`) |
| `main_menu/localization/english/urban_geo_jokser_l_english.yml` | **ours**: one tooltip line per climate rule |
| `in_game/common/location_ranks/00_default.txt` | **GENERATED** by `tools/regen_location_ranks.ps1` from the current vanilla file + our `allow` delta |
| `tools/snippets/allow_snippet_<rank>.txt` | the `allow` delta: a `trigger_if` chain on climate, one `custom_tooltip` line per climate |
| `tools/history/` | the original author's `location_ranks` and our v1 geography rules, for reference |

**After every game patch** run `powershell -ExecutionPolicy Bypass -File tools\regen_location_ranks.ps1` so
`location_ranks` follows vanilla (the original author's copy had gone stale: no `upgrade_from`, `tier`, trade-centre power,
food-production multiplier, mills efficiency...). All `.txt` / `.yml` files keep a UTF-8 BOM.

## Rules (v2, 2026-11-19): one branch per climate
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
- a **valuable RGO** (silk, saffron, cotton, gems, silver, gold, incense) allows a town and a city (no city in the arctic).

- a **market center** allows a city (not in the arctic), since v1.1: trade made places like Nuremberg (woods, sand,
  the Pegnitz not drawn) great cities regardless of the site.

Wetlands have no separate rule (about 89% already have water; canals are not on the map).

## Province caps and the city gate (v1.1, 2026-11-24, experiment)
Settlements = towns + cities + megalopolises; cities = cities + megalopolises. Each institution the location's OWNER
has embraced adds its own bonus, in any order:

| Province size (locations) | 1-3 | 4-5 | 6+ |
|---|---|---|---|
| base (the original's caps) | 1 (1) | 2 (1) | 3 (1) |
| + global_trade (age 4) | - | +1 | +1 |
| + manufactories (age 5) | +1 | second city | second city |
| + industrialization (age 6) | second city | - | +1 |
| all three | 2 (2) | 3 (2) | 5 (2) |

(settlements, cities in brackets)

**City gate:** at least **5,000 burghers** in the location (`urb_location_burghers >= 5`) instead of vanilla's
`population >= 30`, which counts the whole location - peasants and laborers included - so any populous rural district
qualified.

**Megalopolis gate (1.1.4):** at least **25,000 burghers** (`urb_location_burghers >= 25`) instead of vanilla's
`population >= 400`; vanilla's market center, capital and independent owner stay. About 153 market centers exist
worldwide (94 of them capitals), so the rank stays rare: in the 1700 save of run a9738f36 only Naples and Venice
qualified in Europe (Constantinople is a megalopolis from the start). Burghers are flat across big cities (Paris 9.9k,
London 18.2k, Amsterdam 6.7k in that save) - the AI does not build them up; a player can.

Why (observer run 6a819256, 1700 save, Europe; history from de Vries 1984, `europop` dataset):
- 282 European locations had 8,000+ burghers vs 224 historical cities of 10,000+ in 1700, so burghers are a good
  "real city" signal; total population is not: Great Britain had 40 cities and 10 towns, many of them mining or
  farming districts (Glossop, Dingwall, Oban, Islay) with 2-6 thousand burghers.
- A burgher building level holds about 0.155 thousand burghers. A town supports about 40-50 building levels
  (25 from the rank, +0.05 per thousand pops, +25/50/100% in ages 4/5/6), so 8,000 burghers (~52 levels) was out of
  reach for almost every town (32 of 687 in Europe); 5,000 (~32 levels) was already met by 160.
- Historically 1 city of 10k+ per province was the rule; 2-7 occurred only in Holland, Flanders / Brabant, Andalusia,
  Sicily / Apulia and Provence. Cities of 10k+ in Europe: 154 (1500), 220 (1600), 224 (1700), 364 (1800) - growth in
  the 16th and 18th centuries, hence the global_trade and manufactories / industrialization steps.
Validation at design time: 36 of the 1067 start towns / cities fail the rules (accepted). Rivers come from `rivers.png`
(palette indices 3-15; 12-15 are the large rivers), coast and lakes from `locations.png` adjacency.

## History
- v1 (2026-08): water / highland model (`tools/history/urban_geo_triggers.v1_2026-08.txt.bak`).
- v2 (2026-11-19): per-climate rules + food / valuable RGO exceptions.
- v2.1: detailed per-condition tooltips; `location_ranks` generated from vanilla.
- v2.2: the rank-upgrade UI cannot show nested OR / AND ("Current level cannot be automatically flattened"), so each
  climate rule is ONE `custom_tooltip` line. To confirm in game.
- 1.0 of **Urban Limit Reworked** (2026-11-22): moved from the patch kit (`Documents\EU5_UrbanLimit_patch`) into this
  standalone mod.
- 1.1 (2026-11-24, experiment, not yet tested in game): province caps grow with global_trade / manufactories /
  industrialization; a city needs 5,000 burghers instead of 30,000 total population; market centers may always
  become cities (outside the arctic). Rank-upgrade goods demand cut to x2 vanilla (town 3/5/3 -> 2/4/2, city
  8/16/8 -> 4/8/4 glass/masonry/lumber; goods only, the gold price is unchanged), since the burgher gate now filters.
  First check (1400 save, Europe): no organic upgrade below 5,000 burghers (the two new cities, Vilnius and Lviv, come
  from flavor events); 32 of 85 cities and 1 town (Nuremberg) had 5,000+ burghers.

## FIXED (1.1.1, 2026-11-24): the caps count per MAP province (province_definition), not per owner's province
Until 1.1.1 `urban_limit_caps_values.txt` counted size, settlements and cities through the location's `province`, which in EU5 is
the OWNER's administrative province: a map province split between two countries is two `province`s. So each owner gets
its own slots, and the size used for the cap is only that owner's part. Seen in the 1550 save (run a9738f36): second
cities with no institution embraced anywhere - Lodi (LDI) next to Cremona (MLO), Chioggia (FER) next to Venice (VEN),
Macerata and Ascoli (NAP) next to Ancona (FER). Treviso (VEN, same `province` as Venice) is correctly blocked.
Fix: use `province_definition` (location link, vanilla `capital.province_definition`) with
`any_location_in_province_definition` / `every_location_in_province_definition` for size, settlements and cities.
The AI's own limit is also "per province definition" (`AI_PROVINCE_DEFINITION_MAX_URBANIZATION`). Existing extra
cities stay (no downgrade). Applied in 1.1.1 (vanilla precedent for the scope: `building_types/unique_buildings.txt`).
1.1.3: a map province also holds locations with no owner (wastes, uncolonized), which have no rank - `location_rank =`
logged "Event target link 'location_rank' returned an invalid object" (1216 lines by 1600). Now `location_rank ?=`,
and the province size counts only owned locations (`exists = owner`), so wastes do not raise the cap.

**Known limitation:** `allow` is checked only when an upgrade STARTS, and an upgrade in progress does not change the
rank yet, so two upgrades started at about the same time in one map province (e.g. Bohemia and the Upper Lusatian
free city) can both pass and exceed the cap by one. No trigger detects a rank upgrade in progress
(`num_civil_constructions` also counts buildings). Rare and harmless: the province is then full. Left as is.

## AI urbanization limit (1.1.2, 2026-11-24)
`loading_screen/common/defines/urban_limit_ai_defines.txt`: `NAI: AI_PROVINCE_DEFINITION_MAX_URBANIZATION` 0.2 -> 0.6.
Vanilla lets the AI urbanize at most ceil(0.2 x locations) of a map province - one settlement in every province of
1-5 locations. In the 1550 save all 308 European provinces of 4-5 locations had exactly one (Bohemia: Prague, Plzen,
Brno, Olomouc... one each), so our caps were never reached and the institution bonuses could not be used by the AI.
At 0.6 the AI may go to 3 (4-5 locations), 4 (6), 5-6 (8-10); our caps are the binding limit. Found from the AI's
own debug strings in the exe ("Too many towns in province definition").
First result (1600 save, Europe): 206 new towns since 1550, average 27.9k people, 1.8k burghers, development 28 -
only 21 under 10k people, so no half-empty towns. Bohemia / Moravia / Silesia: 8 -> 17 towns. Cities 256 vs 220
historical cities of 10k+ (de Vries); Italy and the north German / Low Countries core match, Iberia is short
(18 vs 37, the Andalusian agro-towns have few burghers), central Europe and Poland run high.

## 1.2 EXPERIMENT (2026-11-26): control from a town council, not from the town rank
Problem: the AI founds towns everywhere, many without burghers (P&P 1550: 345 of 1135 towns under 1,000 burghers;
our run 1600: 89 of 919). The AI's building utility counts "Utility from increasing average control" (exe debug
string), and the town rank gives `local_max_control = 0.05` for free.
Change:
- **Town rank:** `local_max_control = 0.05` removed (generator anchor in `regen_location_ranks.ps1`). City (+10%) and
  megalopolis (+20%) keep theirs.
- **Early council hall** (`building_types/urb_council_hall.txt`, REPLACE_OR_CREATE of vanilla) is the town council:
  +5% max control (vanilla +2.5%), 100 burghers, built like a marketplace (180 days, not `expensive`), timber only
  (`urb_council_hall_construction`: lumber 0.95), upkeep lumber 0.1 + beeswax 0.02 (vanilla paper 0.2 + books 0.05: for
  ~1,070 halls that would have been ~45% of world paper and ~55% of world books output in 1341; lumber and beeswax are
  ~3% each).
- **Available from 1337:** `TRY_INJECT:written_alphabet` unlocks it (an age-1 root that 1885 of 1927 countries have at
  the start); vanilla `early_council_hall_advance` (age 2) still unlocks it too.
- **Council hall (age 3) +10%, modern council hall (age 5) +15%** (vanilla +5% / +10%; REPLACE_OR_CREATE copies of
  vanilla otherwise). A town with its hall has exactly vanilla control from age 3 on (vanilla rank 5% + hall 5% / 10%);
  only the first step is lower (5% vs vanilla 7.5% with the early hall) - the price of no free control from the rank.
- **Every starting town, city and megalopolis gets one** through the town templates: the generator writes
  `in_game/common/town_setups/00_default.txt` from vanilla with `early_council_hall = 1` in each of the 118 templates
  (every ranked 1337 location, vanilla and RSF, uses a `town_setup`). The hall is there from the first day, so the start
  keeps its control. New towns have to build their own. (First try was an `on_game_start` `construct_building`; it
  failed validation without `cost_multiplier_reason` and its halls finished only after the start, so control had to
  catch up - dropped.)
- Production methods renamed `urb_*_council_hall_maintenance`: an override with the vanilla PM name is rejected
  ("duplicated production method name"), so the hall kept vanilla's paper + books upkeep in the first test.
- NEW GAME ONLY: in an existing save towns lose the rank control and have no hall.
To check in game: error.log; that starting towns really have the hall; AI hall building; average control of big
countries; number of towns and the share under 1,000 burghers.
Result (run without P&P, Europe, 1500): 849 towns, 115 cities; towns under 1,000 burghers 11% (1.1 run 15%, P&P 34%);
halls in 79% of the new towns and 114 of 115 cities. Accepted.

### Prosper or Perish compatibility (separate mod, `tools/regen_pp_compat.ps1`)
P&P replaces `main_menu/setup/1337/07_cities_and_buildings.txt` with its own ranks and no `town_setup` (its starting
buildings come from `building_manager` lists), so our template halls never apply there. The generator writes the
separate mod `mod/Urban Limit Reworked - Prosper or Perish compatibility` with
`main_menu/setup/1337/14_urb_pp_council_halls.txt` (BOM-free): one `early_council_hall = { tag level location }` per
town / city / megalopolis in P&P's 07 file (1010 on 2026-11-26), owner from RSF's `10_countries*.txt` if RSF is
installed, else vanilla's. RSF's own `07_cities_and_buildings_RSF.txt` locations are skipped (they keep `town_setup`).
P&P's `INJECT:early_council_hall` (can_close = no) composes with our REPLACE_OR_CREATE. Load order: RSF, Urban Limit,
P&P, then the compat patch. Re-run after P&P / RSF updates.

## English text for every game language (1.2.1, 2026-11-29)
Players with the game in another language saw raw keys / empty tooltips for the mod's own texts (rank gates,
province caps, geography rules, council-hall upkeep names). `tools/regen_loc_languages.ps1` copies both
`*_l_english.yml` files to the other 10 game languages (taken from the game's localization folders) with the header
`l_<lang>:`, UTF-8 BOM and the same line endings. The mod only adds new keys (checked: none of its 23 keys exists in
vanilla), so the copies never hide the game's own translations. **Re-run it after every change to the English files.**

## Potential limit (not applied): town population gate 5 -> 10
Seen with Prosper or Perish (run 18a3081e, 1500 save, Europe; AI urbanization 0.6 from 1337): of 715 towns founded
since 1337, **143 have under 10,000 people** - avg 7.4k people, 0.4k burghers, tax 2.8 (a rural location averages
18.4k people and tax 3.0), i.e. villages with a town rank. Mostly south Germany, Rus' / Ruthenia, Balkans, Hungary;
plain farming RGOs (wool, wheat, millet, fiber crops, legumes). In our run without P&P there were only 25 towns under
10k in 1501 (AI urbanization was still 0.2 then), so check a run WITHOUT P&P and with 0.6 from the start first.
Candidate gates (location_ranks town allow, a generator replace like the city one):
- **population 5 -> 10** (cleanest): would have blocked 143 of the 715 new towns (20%); 2268 rural locations still
  qualify. 15 -> 247 (35%), 20 -> 331 (46%).
- development: weak (small towns 19.8 vs normal new towns 22.9).
- prosperity, market access, control: no difference between the groups.
- not measured yet: no town next to another town/city (vanilla precedent: the grant-town-rights parliament issue,
  `NOT = { any_neighbor_location = { is_city = yes } }`), or a road to the capital.
Do NOT lower the AI define instead: below 0.6 the AI cannot use the institution caps.

## TODO: named exceptions
Historical cities that the map flags cannot tell from empty desert:
- cities in the 1337 setup that fail the CITY rule: Sijilmasa (also fails town), Timbuktu (also fails town; the Niger
  is not drawn), Al-Ahsa (spring oasis), Turpan (karez), Urgench (the Amu Darya is not drawn);
- future growth: Mecca (town via fruit, never a city), Kerman and Qazvin (town yes, city no), Kashan (neither; RGO livestock).
- Left out on purpose: the Sahel towns (Walata, Koumbi Saleh, Njimi), Karakorum, the Chinese loess "mountain" towns,
  Leh, Kalyan / Kanchipuram / Mani.
Possible methods: a `location_key` list, or a location flag / modifier set on game start for the listed keys.

## Credits
The province caps, their tooltips and the original idea come from **Urban limit** by **Emperor VI**, part of his
Total Realism Mod (Steam Workshop id 3688963094).
