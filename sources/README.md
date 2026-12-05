# Source data (not included)

The raw files are never committed. Download them into this folder, with these names, and the dbt project reads them (`dbt/models/staging/_sources.yml` holds the exact read statements, licences and extraction dates).

| File to create here | Where to get it | Extracted on |
|---|---|---|
| `validations-reseau-ferre-nombre-validations-par-jour-3eme-trimestre.csv` (Q3 2025, `;` separated) | https://www.data.gouv.fr/datasets/validations-sur-le-reseau-ferre-nombre-de-validations-par-jour-3eme-trimestre-2025 | 2026-11-22 |
| `validations-reseau-ferre-nombre-validations-par-jour-4eme-trimestre.csv` (Q4 2025) | https://www.data.gouv.fr/datasets/validations-sur-le-reseau-ferre-nombre-de-validations-par-jour-4eme-trimestre-2025 | 2026-11-22 |
| `validations-reseau-ferre-nombre-validations-par-jour-1er-trimestre.csv` (Q1 2026) | https://www.data.gouv.fr/datasets/validations-sur-le-reseau-ferre-nombre-de-validations-par-jour-1er-trimestre-2026 | 2026-11-22 |
| `validations-reseau-ferre-nombre-validations-par-jour-2eme-trimestre.csv` (Q2 2026) | https://www.data.gouv.fr/datasets/validations-sur-le-reseau-ferre-nombre-de-validations-par-jour-2eme-trimestre-2026 | 2026-11-22 |
| `zones-de-correspondance.csv` | https://data.iledefrance-mobilites.fr/explore/dataset/zones-de-correspondance/ | 2026-11-22 |
| `relations.csv` | https://data.iledefrance-mobilites.fr/explore/dataset/relations/ | 2026-11-29 |
| `arrets-lignes.csv` | https://data.iledefrance-mobilites.fr/explore/dataset/arrets-lignes/ | 2026-11-29 |
| `calendrier-scolaire.csv` | https://data.education.gouv.fr/explore/dataset/fr-en-calendrier-scolaire/ (filtered: Zone C, academies of Créteil, Paris and Versailles) | 2026-11-22 |
| `jours_feries_metropole.csv` (`,` separated) | https://www.data.gouv.fr/datasets/jours-feries-en-france | 2026-11-22 |

The file names above are the ones the dbt project reads: rename a download if its name differs. The quarter numbers in the names are not chronological (the 1st and 2nd quarter files are 2026, the 3rd and 4th are 2025). The portals update some of these datasets daily (relations, stops and lines): a download made later than the dates above can differ from the figures in `docs/FINDINGS.md`. The control figures that must hold on the validation files are in [../dbt/MODEL_PLAN.md](../dbt/MODEL_PLAN.md): 1,871,436 rows and 2,231,384,058 validations over 365 days.

Check the licence shown on each dataset page when you download, and see [../NOTICE.md](../NOTICE.md).
