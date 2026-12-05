# dbt model plan

How the models were planned: start from what the dashboard asks of the data, then work back to the inputs. The method is in [../docs/METHOD.md](../docs/METHOD.md); this file is the plan it produced for this POC. The model descriptions in the `.yml` files are authoritative; this plan gives the reasoning and the expected figures.

## What the seven charts ask of the data

| No. | Chart | Needed as input |
|---|---|---|
| 01 | weekly line | validations per day, ISO week, school vacations |
| 02 | stacked monthly bars | validations per day and per profile |
| 03 | map of zones | validations per zone, profile share, latitude and longitude, department |
| 04 | top 15 zones | validations per zone and profile, department |
| 05 | heatmap, weekday by week | validations per day for one zone, weekday, week |
| 06 | grouped bars by day category | validations per day, zone and profile, day category (JOHV, SAHV, JOVS, SAVS, DIJFP), number of days per category |
| 07 | scatter plot | per zone: share of Workers, weekend share, volume |

## Models

| Layer | Model | Grain (1 row =) | Role |
|---|---|---|---|
| source | `validations.daily` | 1 row of the 4 CSV files | the four files read by one pattern, all as text (`all_varchar`), declared in `models/staging/_sources.yml` |
| source | `zones.interchange`, `zone_relations.relations`, `stop_lines.line_stops`, `school_calendar.periods`, `public_holidays.days` | 1 row of a file | files produced elsewhere (licences in `_sources.yml` and in [../NOTICE.md](../NOTICE.md)) |
| seed | `seed_id_corrections` | 1 identifier correction | written by hand; key (identifier, label) because 74000 is shared by two stations; one reason column per row |
| seed | `seed_ticket_profile` | 1 ticket type | maps each ticket type to one of the 5 profiles |
| staging | `stg_validations__daily` | 1 validation row | typing and normalisation only |
| staging | `stg_zones__interchange` | 1 zone | typing; department from the INSEE code (first two characters of `ZdCPostalRegion`, which holds INSEE codes, not postal codes); raw zone type (`ZdCType`), the mode in French is built in `dim_zone` |
| staging | `stg_school_calendar__periods`, `stg_public_holidays__days`, `stg_zone_relations__relations`, `stg_stop_lines__line_stops` | 1 period, 1 public holiday, 1 zone-stop relation, 1 line-stop pair | typing; school dates without time zone, line identifiers without the `IDFM:` prefix |
| intermediate | `int_zone_lines` | 1 (zone, non-bus line) pair | lines serving each zone, typed join on `ArRId` or `ZdAId`, deduplicated |
| intermediate | `int_validations_resolved` | 1 validation row (grain of staging) | identifier corrections, profile and department added; a join never drops a row |
| mart | `dim_zone` | 1 zone | 957 zones (metro, rail and tram of the 8 departments): name, department, municipality, coordinates, mode in six values (Métro, RER, Transilien, RER et Transilien, Autre ferroviaire, Tramway), lines served |
| mart | `dim_day` | 1 day | 365 days: week, weekday, school vacations, public holiday, bridge day, IDFM day category, complete-week flag |
| mart | `fct_validation_daily` | **1 day × 1 zone × 1 ticket type** | core of the dashboard (charts 01, 02, 05, 06 and 07); the profile is a property read from the ticket type |
| mart | `agg_zone_profile` | 1 zone × 1 profile | `validation_count` for charts 03 and 04; shares are computed in the chart queries |

The grain of the fact table is day × zone × ticket type (1,777,635 rows). It is not day × zone × profile (1,302,728 rows): several ticket types map to one profile, so a profile grain would lose the ticket split the weekly lines need.

`int_calendar_days`, planned first, was dropped: the calendar logic lives in `dim_day`. A daily-by-department-by-profile aggregate was also dropped (no measured gain).

## What the staging of validations does (observed on the data)

- The four CSV headers are identical (with a byte-order mark): one file pattern is enough.
- `JOUR` is always `yyyy-mm-dd`.
- `ID_ZDC` is an integer (Q3), an integer followed by `.0` (Q1, Q2, Q4), empty (2,616 rows) or `-1.0` (1,163 rows in Q4). It is converted through a double, then an integer; empty and `-1` become NULL before correction.
- `NB_VALD` is an integer or an integer followed by `.0` (all of Q2), with no real decimals: lossless conversion.
- `CODE_STIF_TRNS` has a trailing `.0` on all of Q2 (464,229 rows): removed by a regular expression, the column stays text. `CODE_STIF_RES` and `CODE_STIF_ARRET` contain `ND` (1,985 and 2,057 rows): kept as is and documented.
- `CODE_STIF_RES` and `CODE_STIF_ARRET` stay text, never integers: the stop code has leading zeros (for example `00490909` for Orly airport) and is used to match rows that have no valid zone identifier.
- 644 keys (day, codes, identifier, label, ticket) appear twice, all for PTE DE CLICHY in Q4, with different `nb_vald` values: complementary rows, they are summed, not deduplicated.
- `CATEGORIE_TITRE` has 8 spellings, including one without the accent on "Solidarité" (71,214 rows), normalised.

## Expected figures (checked at each step)

- Staging of the validations: 1,871,436 rows, 2,231,384,058 validations, 365 distinct days, no empty day.
- By quarterly file, in file-name order (1st, 2nd, 3rd, 4th quarter file, which is Q1 2026, Q2 2026, Q3 2025, Q4 2025): 458,336 / 464,229 / 468,226 / 480,645 rows; 579,185,388 / 579,350,789 / 483,634,747 / 589,213,134 validations.
- After `int_validations_resolved`: same rows, same total. Share of validations matched to a zone: 99.58% before the corrections, 99.98% after; remaining "Inconnu": 538,609 validations (0.024%).
- No NULL profile. Shares by profile: Workers 53.3%, Occasional 17.9%, Youth 16.0%, Solidarity 10.8%, Other 2.0%.
- `fct_validation_daily`: 1,777,635 rows, total 2,231,384,058. `dim_zone` 957, `dim_day` 365, `agg_zone_profile` 3,740.
- Tests: 15 singular tests in `tests/assert_*.sql` (conservation of the total at each layer, grain uniqueness, valid ticket types, zones present in `dim_zone`, and `assert_control_figures` which fixes the mart figures above), generic tests in the `.yml` files, and 11 unit tests. A full `dbt build` returns 107 results: 106 succeed and 1 is a known warning (2008-05-01 appears twice in the public-holiday file, outside the study period).

## Decisions

1. **Latitude and longitude.** Zone coordinates come in Lambert 93. Options: (a) the DuckDB `spatial` extension; (b) a one-off Python script; (c) a SQL conversion macro. Chosen: (a). It loads with the driver built into dbt 2.0.12 and the conversion of 5 zones matches `pyproj` to within 0.000001 degree; 748 of 748 zones fall inside their department.
2. **Language.** Column names in English. Display values (profiles, day categories) stay in French because the dashboard is French: a deliberate exception, glossary in the README.
3. **Partial weeks.** The only incomplete weeks are the one of 2025-06-30 (6 days in the period) and the one of 2026-06-29 (2 days). `dim_day.is_complete_week` flags them; hiding them is a choice made in the dashboard.
4. **Bridge days.** The school calendar holds one bridge day, Ascension (Friday 2026-05-15), classed DIJFP. Other bridges stay working days: choosing a bridge from the drop being studied would be circular.
5. **Bercy.** The zone serves metro lines 6 and 14 and TER trains; its mode is "Autre ferroviaire" because the mode follows the IDFM referential. 7,813,135 validations (0.35%). Documented as a known limit, no model change.

## Not verified

- The mean number of source rows per weekday falls from 5,323 (November 2025) and 5,226 (December) to 5,148 (January 2026) and 5,160 (February), measured on the source files; whether validations fall with it was not checked. A series break to examine before modelling long series.
- The station MAGENTA is said to exist only in 2026, yet 1,280 of its rows exist under identifier 74000: the break may be an artefact of the identifier.

## Build order

1. Sources and staging of the validations. 2. Seeds and `int_validations_resolved`. 3. Zones with coordinates and lines, calendar. 4. Marts. 5. Check that dbt Charts reads the marts read-only.
