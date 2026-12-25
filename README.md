# dashboard-or-agent

**Can a classic BI dashboard be replaced by a dashboard defined as code and by a natural-language analytics agent?** A test on an open dataset, measured against control figures known in advance.

The dataset is the daily validations on the Île-de-France rail network (Île-de-France Mobilités), four quarters, 2.2 billion validations. The same three dashboards were built three times, with [dbt Charts](https://github.com/dbt-labs/dbt-charts) (YAML), Tableau Public (the free edition of a classic BI tool) and [Nao](https://getnao.io) (a natural-language agent), on top of one [dbt](https://www.getdbt.com) project and a local DuckDB.

The part meant to be reused is the **method**, not the transport figures.

Île-de-France Mobilités (IDFM) is the transport authority of the Paris region. A "validation" is one tap of a ticket or pass at a gate or validator; the open data counts them per day, stop and ticket type.

## Short answer

- **dbt Charts** rebuilt the three dashboards as YAML, within the limits listed in [FINDINGS.md](docs/FINDINGS.md), section 4.
- **Nao** answered 3 of 5 questions exactly, 1 correctly under a different definition than my benchmark, and missed 1 (an anomaly I expected; it reported other real ones). One model, one run per question.
- **A semantic layer** (added on 2026-12-25) mattered when the words were ambiguous. On these transport data, no measurable change: 29 correct answers out of 30 without it, 30 with it. On a second dataset of job offers, answers that follow the definition of the project went from 8 to 29 out of 30. See [SEMANTIC_LAYER.md](docs/SEMANTIC_LAYER.md).
- **Not tested here**: a cloud warehouse, business users.
- So this does not show that a BI tool can be replaced. It shows how to find out, and where the gaps appeared.

## Screens

Data: Île-de-France Mobilités (ODbL, Licence Ouverte 2.0), see [NOTICE.md](NOTICE.md). The screenshots are works produced from those data, not MIT-licensed code.

### dbt Charts

![Network view: weekly validations by ticket, monthly by profile, ticket split](docs/images/network.png)

*The three dbt Charts dashboards, rendered from YAML. Labels are in French, see the glossary.*

![Territory view: bubble maps of validations by zone and the 15 zones with most validations](docs/images/territory.png)

![Station view: weekday by week heatmap, average per day category, share of workers against weekend share](docs/images/station.png)

### Tableau Public

The same three dashboards in Tableau Public (screenshots cropped above the footer, where the attribution notice of [NOTICE.md](NOTICE.md) applies; the basemap credit stays on the map):

![Tableau Public, Network](docs/images/tableau_network.png)
![Tableau Public, Territory](docs/images/tableau_territory.png)
![Tableau Public, Station](docs/images/tableau_station.png)

### Nao

The same three views as a Nao story, built from natural-language prompts (cropped the same way; the Territory map carries its Esri credit):

![Nao, Network](docs/images/nao_network.png)
![Nao, Territory](docs/images/nao_territory.png)
![Nao, Station](docs/images/nao_station.png)

The agent can also be questioned in plain language. One of ten open questions, with its answer recomputed in [docs/QUESTIONS.md](docs/QUESTIONS.md):

![Nao chat, five figures for an elected official](docs/images/nao_q10_elected_official.png)

## Start here

| If you want | Read |
|---|---|
| the method, rule by rule, with one example from this POC each | [docs/METHOD.md](docs/METHOD.md) |
| what was found: dbt, dbt Charts, Tableau Public, Nao, compared on the same dashboard | [docs/FINDINGS.md](docs/FINDINGS.md) |
| ten open questions put to Nao, and what recomputing its answers found | [docs/QUESTIONS.md](docs/QUESTIONS.md) |
| the dbt models and the figures expected at each step | [dbt/MODEL_PLAN.md](dbt/MODEL_PLAN.md) |
| the first feasibility test of dbt Charts | [docs/DBT_CHARTS_FEASIBILITY.md](docs/DBT_CHARTS_FEASIBILITY.md) |
| the licences and attributions of the data | [NOTICE.md](NOTICE.md) |

## What is in the repository

```
dbt/                    dbt project: 12 models, 2 seeds, 82 tests, 11 unit tests
dashboard_dbt_charts/   3 dashboards in YAML (network, territory, station), theme, outlines
nao/                    Nao configuration and 5 test questions with their reference SQL
tableau/                the Tableau Public workbook (XML) of the same dashboards
sources/                where to download the raw data (nothing is committed)
docs/                   method, findings, first feasibility test
```

There is **no data** in the repository, except two small hand-written seed files (`dbt/seeds/`) and the department outlines used as a map background (`dashboard_dbt_charts/geo/`). See [sources/README.md](sources/README.md) to download the rest.

## Control figures

If your run does not reproduce these, stop and find out why (that is the method).

| Check | Expected |
|---|---|
| Rows in the four quarterly files | 1,871,436 |
| Validations in the four quarterly files | 2,231,384,058 over 365 days with no gap |
| One quarter, Q4 2025 | 480,645 rows, 589,213,134 validations |
| `fct_validation_daily` | 1,777,635 rows |
| `dim_zone` / `dim_day` / `agg_zone_profile` | 957 / 365 / 3,740 rows |
| Share of validations matched to a zone | 99.98% (538,609 validations without a zone) |
| `dbt build` | 107 results: 106 succeed, 1 known warning |

The mart rows of this table (`fct_validation_daily`, `dim_zone`, `dim_day`, `agg_zone_profile`, the share matched to a zone) are enforced by [dbt/tests/assert_control_figures.sql](dbt/tests/assert_control_figures.sql), and the staging totals by `dbt/tests/assert_stg_validations_conserved.sql`.

## Reproduce

Prerequisites: dbt v2 (the Rust engine, not the Python dbt 1.x; install it following the [dbt documentation](https://docs.getdbt.com/docs/local/install-dbt-v2); that installer puts the binary in `~/.local/bin/dbt` and gives the latest version (how to pick 2.0.12 was not tested here); check with `dbt --version`), [uv](https://docs.astral.sh/uv/) for dbt Charts, and the DuckDB command line to check figures. The version pinned is dbt 2.0.12 ([dbt/requirements.txt](dbt/requirements.txt)), with which the project was built on 2026-11-29 (106 results at that date). The current 107 results, which include the control-figures test, were measured with dbt 2.0.13 on 2026-12-05, in a cold reproduction from the sources; they were not re-measured with 2.0.12. Tableau Public and Nao are optional.

**1. Download the source files** into `sources/` (see [sources/README.md](sources/README.md)).

**2. Build the warehouse and run all the tests**, from the dbt folder (the warehouse path is relative):

```bash
cd dbt
dbt build --no-send-anonymous-usage-stats
```

The connection profile (`dbt/profiles.yml`) is committed: a local DuckDB file, no secret, so no setup is needed. Expected: the 107 results above, then `warehouse.duckdb` in `dbt/`. The one warning is `unique_stg_public_holidays__days_holiday_date` (2008-05-01 appears twice in the public-holiday file); any other warning or failure is a gap to investigate. On a later extraction of the sources, `assert_control_figures` is expected to fail, by design: the referentials and files are updated by the portals, so the figures moved; find out why before going further. Check one figure independently:

```bash
duckdb -readonly warehouse.duckdb -c "select count(*), sum(validation_count) from fct_validation_daily"
```

Expected: 1,777,635 rows and 2,231,384,058 validations.

**3. Serve the dbt Charts dashboards** (after step 2: they read `dbt/warehouse.duckdb`). Step 2 leaves you in `dbt/`: go back to the repository root first (`cd ..`). The map background must be loaded from an http(s) address, so serve the outlines from a local server bound to `127.0.0.1` (port 8765, as declared in `dbt_charts.yml`), in one terminal:

```bash
python3 -m http.server 8765 --bind 127.0.0.1 --directory dashboard_dbt_charts/geo
```

and the dashboards in another terminal, also from the repository root:

```bash
cd dashboard_dbt_charts
uvx --from dbt-charts==0.13.0 dct --no-send-anonymous-usage-stats serve --detach --port 8801
```

Port 8765 must be free: it is written in `dashboard_dbt_charts/dbt_charts.yml` (`geo_sources.url`); if you change the port, change it in that file and in the `http.server` command above.

The three dashboards are then at `http://localhost:8801/reseau/`, `/station/` and `/territoire/`. Stop the server with `uvx --from dbt-charts==0.13.0 dct --no-send-anonymous-usage-stats serve --stop --port 8801`, and stop the map server with `Ctrl+C`. At startup the tool prints `ERR-GEO-SOURCE-UNAVAILABLE` for the Territory view even though the map is then displayed in the served page.

dbt Charts is pre-1.0 and its syntax is expected to change: keep the version pinned (`dashboard_dbt_charts/requirements.txt`). The tool sends anonymous usage statistics unless that flag is given. Note that `dct render` does not load the map background (error `ERR-GEO-SOURCE-UNAVAILABLE`): take captures from the served page.

**4. Nao (optional).** Nao 0.4.9 reads DuckDB 1.x, while dbt 2.0.12 writes DuckDB 2.0 files, so write a copy of the marts in a compatible storage format, at the repository root where `nao/nao_config.yaml` expects it:

```bash
# from the repository root (from dbt/, run `cd ..` first)
rm -f nao_poc_compat.duckdb
duckdb -c "ATTACH 'nao_poc_compat.duckdb' AS dst (STORAGE_VERSION 'v1.5.0'); ATTACH 'dbt/warehouse.duckdb' AS src (READ_ONLY); CREATE TABLE dst.fct_validation_daily AS FROM src.main.fct_validation_daily; CREATE TABLE dst.dim_zone AS FROM src.main.dim_zone; CREATE TABLE dst.dim_day AS FROM src.main.dim_day; CREATE TABLE dst.agg_zone_profile AS FROM src.main.agg_zone_profile;"
```

Then install `nao-core` with the `duckdb` and `gemini` extras, put your own model key in an untracked `.env` (`GEMINI_API_KEY`, never committed), and run `nao` from the `nao/` folder. Set `POSTHOG_DISABLED=true` first: telemetry is on by default. The chat server listens on all network interfaces by default: start it only while testing. Schemas and table extracts are sent to the model provider, so use open data only. The five test questions and their reference SQL are in `nao/tests/`; the expected figures and the agent's answers are in [docs/FINDINGS.md](docs/FINDINGS.md), section 7.

**5. Tableau Public (optional).** `tableau/idfm_validations_v8.twb` is the workbook definition (XML). It reads CSV exports of the marts from a `tableau/donnees/` folder (for instance `fct_validation_daily.csv`, exported with DuckDB `COPY ... TO ... (HEADER)`). Those exports are derived data and are not committed; the other file names are in the workbook. This path was not re-run from a clean checkout.

## Glossary of the French labels

The data and the dashboards keep their French display values; column names are in English.

| Label in the data | Meaning |
|---|---|
| Jeunes | Youth (ticket Imagine R) |
| Actifs | Workers (Navigo pass) |
| Occasionnels | Occasional riders (short-term tickets) |
| Solidarité | Solidarity (social fares) |
| Autres | Other |
| NON DEFINI | ticket type flagged as an anomaly in the source; counted under Autres |
| Autres titres | "other tickets", a ticket type of the source; counted under Autres |
| Inconnu | station without an interchange zone in the referential |
| JOHV, JOVS | IDFM day categories: working day outside school holidays (HV) / during school holidays (VS) |
| SAHV, SAVS | Saturday outside school holidays / during school holidays |
| DIJFP | Sunday, public holiday or bridge day |

Stations, lines and zone names are proper names and are not translated.

## Known display defect (dbt Charts 0.13.0)

The scatter plot of the Station view shows a stray point at (0, 0) and an entry "undefined" in the "Mode" legend: the tool seems to draw the baseline of the scatter with a point that inherits the shape channel (issue #187 on `dbt-labs/dbt-charts`). Isolated by variants: present with or without the theme, absent without `shape: Mode`. Kept, because the shape by mode is worth more than the artefact.

## Modelling choice

The Station and Territory views leave out the 538,609 validations that have no zone (0.024% of the total): they cannot be placed on a map or in a zone. They stay in the totals of the Network view.

## Versions

dbt 2.0.12 (DuckDB 2.0.0 embedded) · DuckDB command line 2.0.x · dbt Charts 0.13.0 · Tableau Public Desktop (the workbook declares build 2024.3.0; the story PDF was exported by build 20263.26.1118.1554, i.e. 2026.3) · nao-core 0.4.9 (0.4.11 was the latest when this was written, not tested).

## Licences

Code and texts: [MIT](LICENSE); the screenshots in `docs/images/` are not (see [NOTICE.md](NOTICE.md)). Data: licences of the original sources (ODbL, Licence Ouverte 2.0), see [NOTICE.md](NOTICE.md).

## Limits

A single person built and tested this, on one dataset, with one language model per question and one run each. dbt Charts on a cloud warehouse, Nao's PDF export in its latest release, and adoption by business teams were not tested. The full list is in [docs/FINDINGS.md](docs/FINDINGS.md), section 10.
