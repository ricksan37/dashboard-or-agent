# Notice: licences and data attributions

This project is independent: it is not affiliated with, nor endorsed by, Île-de-France Mobilités or any other data provider named below. This notice is not legal advice.

## Code and documentation

The code and the documentation of this repository (dbt project, dashboard definitions, Nao configuration, the texts in `docs/`) are under the MIT licence, see [LICENSE](LICENSE).

## Data

This repository contains **no data from the sources below**, except the two small hand-written seed files in `dbt/seeds/` (part of the code, MIT) and the department outlines in `dashboard_dbt_charts/geo/` (Licence Ouverte 2.0, see below). The source files are downloaded by the reader, see [sources/README.md](sources/README.md).

### Derived database

The warehouse built by the dbt project (`warehouse.duckdb`) and any extract made from it, for instance the data extract of a published Tableau Public workbook, is a database derived from the ODbL sources below. It is not distributed in this repository. Wherever it is made available to the public, it is offered under the ODbL, and the method to rebuild it from the sources is this repository (the dbt project and the README).

### Attribution notice (to display with any dashboard or export)

> Contient des informations de “Validations sur le réseau ferré : nombre de validations par jour” (T3 2025, T4 2025, T1 2026) et de “Arrêts et lignes associées” (Île-de-France Mobilités), mises à disposition sous la licence ODbL. Validations du T2 2026, zones de correspondance et relations (Île-de-France Mobilités), calendrier scolaire (Ministère de l'Éducation nationale) et jours fériés (data.gouv.fr) : Licence Ouverte 2.0. Données extraites les 22 et 29 novembre 2026.

On the territory view, the source of the outlines is added:

> Contours des départements : IGN, ADMIN EXPRESS, diffusion Région Île-de-France, mis à jour le 28 octobre 2026, Licence Ouverte 2.0.

The Tableau Public workbook adds the credit of its basemap (Mapbox, OpenStreetMap contributors) as displayed by Tableau.

### Sources

| Source | Provider | Licence shown on the original portal | Declared in |
|---|---|---|---|
| Validations on the rail network, number of validations per day: Q3 2025, Q4 2025, Q1 2026 | Île-de-France Mobilités | ODbL (French version) | `dbt/models/staging/_sources.yml` |
| Same, Q2 2026 | Île-de-France Mobilités | Licence Ouverte 2.0 | same |
| Referential of stops: interchange zones | Île-de-France Mobilités | Licence Ouverte 2.0 | same |
| Referential of stops: relations | Île-de-France Mobilités | Licence Ouverte 2.0 | same |
| Stops and associated lines | Île-de-France Mobilités | ODbL (French version). Upstream sources listed by the portal: INSEE, IGN, NaturalEarth, DGCL - BANATIC, MEFR, MAA | same |
| School calendar (Zone C: Créteil, Paris, Versailles) | Ministère de l'Éducation nationale | Licence Ouverte 2.0 | same |
| Public holidays in France (metropolitan) | data.gouv.fr (Etalab) | Licence Ouverte 2.0 | same |
| Départements d'Île-de-France (ADMIN EXPRESS), extract of ADMIN EXPRESS COG 4.0 (IGN), edition of 2026-01-01, updated on 2026-10-28 | Région Île-de-France, from IGN | Licence Ouverte 2.0 | `dashboard_dbt_charts/dbt_charts.yml` |

The licences are those shown on the dataset pages of the original portals when this was checked (2026-12-05). The mirrors of the quarterly files on data.gouv.fr may show "licence not specified": the original portal pages of Île-de-France Mobilités, linked from the dashboards, show the licence. Extraction dates (2026-11-22 and 2026-11-29) are in `_sources.yml`.

### ODbL obligations as understood in this project

- A licence notice on each dashboard (the text above), with links to the dataset pages and to the licence.
- The derived database made available under the same licence (clause 4.4) wherever it is made public, with the method to rebuild it (clause 4.6, option b: the dbt project and the README).
- Not settled: the portal of the national access point for transport data publishes particular conditions for the ODbL version it links to (share-alike limited to data of the same nature, granularity, period and area, and republication on that portal). Whether these apply to the validation files, which are not listed on that portal, was not determined.
- Not verified: the compatibility between the Licence Ouverte 2.0 and the ODbL beyond the statement of the Licence Ouverte that it is compatible with any free licence that requires at least attribution.

### Screenshots (`docs/images/`)

The nine screenshots are works produced from the sources above: the attribution notice applies to them, and they are not covered by the MIT licence of the code. The three dbt Charts captures carry the notice in their footer; the Tableau Public and Nao captures are cropped above it, so the notice of this file applies. Their basemaps are credited by their providers and stay under the providers' conditions: © Mapbox and OpenStreetMap contributors (Tableau Public), © Esri and its partners (Nao). The conditions of Esri for a screenshot used in documentation were not read.

### Third-party material

dbt, DuckDB, dbt Charts, Tableau Public and Nao are third-party tools under their own licences and terms. The workbook file `tableau/idfm_validations_v8.twb` is the author's own XML definition of the dashboards. The fonts Inter and Archivo Black are referenced by name, not shipped here; both are under the SIL Open Font Licence.
