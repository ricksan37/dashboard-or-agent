# Findings from a proof of concept: dbt, dbt Charts, Tableau Public, Nao

Written on 2026-11-29, updated on 2026-11-30 and 2026-12-05. Everything written here was measured or read in this project; whatever was not is marked "not verified" or "not reproduced". The project is a proof of concept (POC): can a classic BI dashboard (Tableau Public) be replaced by a dashboard defined as code (dbt Charts) and by a natural-language analytics agent (Nao)? It was tested on an open dataset, measured against control figures known in advance. The method you can replicate is in [METHOD.md](METHOD.md); this document holds what was found with it.

Traveller profiles keep their French labels in the data and in the dashboards: Jeunes (Youth, ticket Imagine R), Actifs (Workers, Navigo pass), Occasionnels (Occasional riders, short-term tickets), Solidarité (Solidarity, social fares) and Autres (Other). The text below uses the English names, with the French label where a figure is quoted from a screen.

## 1. The project in figures

- **Data**: validations on the Île-de-France rail network (Île-de-France Mobilités), 4 quarters, from 2025-07-01 to 2026-06-30: 1,871,436 rows, 2,231,384,058 validations, 365 days with no gap.
- **Pipeline**: CSV files, dbt 2.0.12 on a local DuckDB, then three dashboards.
- **dbt**: 12 models, 2 seeds, 82 tests, 11 unit tests, 107 results in total (one known and justified warning).
- **Marts**: `fct_validation_daily` 1,777,635 rows, `dim_zone` 957, `dim_day` 365, `agg_zone_profile` 3,740.
- **Matching of validations to zones**: 99.98%. 538,609 validations remain without a zone (0.024%), kept in the totals, absent from the maps.
- **Outputs**: dbt Charts (3 dashboards in YAML), Tableau Public (9 sheets, 3 dashboards, 1 story).
- **Known modelling choice**: the zone Bercy serves metro lines 6 and 14 and TER trains, and its mode is "Autre ferroviaire" (other rail), because the mode follows the IDFM referential ("the strongest mode" of the zone). It carries 7,813,135 validations, 0.35% of the total. It is a classification choice for a mixed zone, not a calculation error; it was documented rather than changed.

## 2. What paid off most (reuse as is)

- **One expected figure per step, computed before looking at the screen.** Every important gap was found this way: a period that stopped on 12-30 instead of 12-31 (gap of 3,411,154), a threshold stuck at a maximum bound that emptied a chart.
- **An independent recomputation** (DuckDB command line on the exported marts) at each reading of a visualization tool. The tool is never the benchmark.
- **Conservation tests in dbt**: the same total before and after each model. The remaining gap is explained, never silently removed.
- **Seeds with a reason column**, and an (identifier, label) key when the identifier alone is ambiguous (74000 was shared by two stations).
- **Decisions as lettered options**, with cost and recommendation.
- **One copy per version** when a file is edited by hand (see the Tableau section): the original is never rewritten.

## 3. dbt (2.0.12, Rust engine)

Encountered or measured:
- YAML is strict: an unexpected key is an error, and a model can only be declared in a single YAML file.
- `require-dbt-version` is not enforced on the root project: pin the version in a dependencies file.
- A unit test must mock every `ref()`, seeds included (error dbt1501). For a source read through `external_location`, the mock is written with `format: sql`.
- DuckDB accepts a single writer. A renamed model leaves its old relation in the database.
- The `spatial` extension works with the driver built into dbt 2.0.12 (Lambert 93 conversion checked to within 0.000001 degree); it is downloaded on first use, so the first build needs network access.
- `--no-send-anonymous-usage-stats` on every command; run dbt from the project folder when paths are relative.

**What carries over to another warehouse (a cloud warehouse, not tested here)**: the layers (staging, intermediate, marts), the conservation tests, the seeds, the code review before commit.
**What does not carry over**: `external_location` and `read_csv` (in production a loading tool feeds the warehouse), and DuckDB-specific syntax, to be rewritten. Whether a given cloud warehouse accepts `qualify` was not verified here.

## 4. dbt Charts (0.13.0, before 1.0)

**Strengths observed**
- A dashboard is a YAML file, versionable, with the SQL query next to the chart.
- A shared theme (`_brand.yml`) gives the same category colours to every view.
- The text rendering (`dct render --format text`) lets you check a dashboard without a browser; the tool emits readability warnings (for instance too many categories on an axis).
- Measured display time: text rendering takes 3.0 to 3.5 s, of which 0.3 s is the launch of `uvx`; the browser takes 0.5 to 0.7 s. Queries on the marts take 3 to 20 ms. The same aggregation on staging (raw CSV) takes 130 to 163 ms against 5 to 7 ms on the fact table: about 20 to 30 times faster (a staging view that re-reads a raw CSV against a materialised table: expected, not a finding about the tools).

**Limits measured on 0.13.0**
- No zoom or pan on maps; the legend of bubble maps cannot be hidden.
- Variables of a tab do not extend to other tabs: one dashboard per view.
- `dct render` does not load the geographic basemap (error `ERR-GEO-SOURCE-UNAVAILABLE`), while the served page shows it. The basemap has to come from an http(s) address, hence a local server.
- Custom tooltips do not exist for maps or the heatmap; on a stacked bar chart, a custom tooltip overlaps the default one.
- The menu of predefined periods is relative to today (a default given as fixed `[start, end]` dates seems possible and is what the dashboards use).
- Two legends (colour and shape) do not merge and show a stray "undefined" entry.
- Pre-1.0 version, syntax likely to change: pin `dbt-charts==0.13.0`.

**Feedback to the vendor**: 23 findings were noted during the build; 7 of them were filed as issues on `dbt-labs/dbt-charts` on 2026-12-05 (#187 to #193). The others are not filed.
**Not verified**: dbt Charts with a cloud-warehouse source.

## 5. Tableau Public (Desktop Public Edition; workbook written by build 2024.3.0, story PDF exported by build 2026.3)

**Official limits** (FAQ and edition comparison page, read on 2026-11-29): 15 million rows per workbook, 10 GB of storage, extracts only (no live connection), formats Google Drive, JSON, Excel, OData, PDF, spatial files, statistics and text. Parquet is not in the list. A published workbook is public and downloadable by default, and the edition is not meant for commercial use.

**Data model**: 4 CSV files linked by relationships (`zone_id`, `day`). Validations without a zone stay in the totals under the value Null (538,609). A department stored as a number has to be converted to a string to become a list filter.

**Rules learned**
- A `FIXED` calculation ignores filters, except those in the context (checked: the "Total" line of R1 follows the period and the profile only when those filters are in the context).
- A "Top N" ranking and the other dimension filters are applied at the same level in Tableau's order of operations (the official page says "applied simultaneously"), so the ranking does not see the other filters: for the Top 15 to take the chosen profile and department into account, those two filters are put in the context. The failure without context was not reproduced here: the filters were put in the context from the start.
- Consequence for the threshold: a threshold computed with `FIXED` applies to the chosen profiles, not to the zone total. It is a gap to document against the dbt Charts version.
- An "at least" filter holds only a minimum; Tableau had wrongly set a maximum taken from another profile, which emptied the chart.
- A colour set on a field applies to all sheets, except for a mix of "ticket type and measure names" (no saved palette): it is set in the legend of the sheet.
- "Entire view" fixes truncated charts in a dashboard.
- A first "Save" did not write the file: check the time and size of the file on disk after each save.

**Tableau "as code"**: a `.twb` workbook is XML. What was done and checked by opening it in Tableau Public:
- recolouring a palette (`<map to='#hex'><bucket>`), including a mix of fields (`multibucket`);
- wiring a filter shared between sheets (`filter-group`), putting it in the context (`context='true'`);
- sorting a ranking (`computed-sort`);
- composing a dashboard (zones in units of 100,000, filter controls `type-v2='filter'` with their `datasource-dependencies` block);
- titling sheets (`layout-options`), writing the captions and size of a story (`storyboard`, `flipboard`, `story-point caption`).
Precautions: keep the CRLF line endings, work on a copy per version, and remember that the rendering is only visible by opening the file in Tableau.

**Not verified**: the rendering of the fonts (Inter, Archivo Black) for a reader of a published workbook. The PDF export of the story worked (3 Letter pages).

## 6. Comparison on the same dashboard (state of 2026-11-30)

| Criterion | dbt Charts | Tableau Public | Nao |
|---|---|---|---|
| Definition | versioned YAML | XML workbook, built through the interface | YAML configuration and a Markdown context folder (`nao sync`) for the agent; dashboards (stories) are created from a natural-language prompt; adjustable global theme (colours, fonts, blocks); custom stories in beta, enabled by an environment variable |
| Data | local DuckDB, marts read-only | CSV extracts (86 MB for the fact table) | local DuckDB read directly (no cloud warehouse needed); Nao's DuckDB is 1.x: write the file in a compatible storage format |
| Filters | variables per dashboard | filters linked by groups, context to master | real ones in a custom story (multi-select lists, date range, slider) with effective defaults; in a classic story, a default declared in the code is not applied on opening (observed four times) |
| Maps | bubbles, local basemap, no zoom | native zoom, online basemap | bubbles with zoom, online basemap (Esri tiles), IGN outlines not provided; no map in a classic story |
| Accessibility | readability warnings | alternative text advised by the FAQ | not tested |
| PDF export | 3-page PDF obtained (one page per view) | PDF of the story obtained (3 Letter pages) | PDF failed in 0.4.9 (probable cause: `puppeteer-core` missing from the `pip` package, a known Nao issue fixed in its code on 2026-11-27 and released in 0.4.10; the fixed version was not tested here); standalone HTML of 2.5 MB (data embedded) and Markdown (images served by the local server) obtained; filters of the offline HTML not verified |
| Publication | local server | public, on Tableau Public | local server on port 5005, which listens on all interfaces by default; sharing with the whole project or with people (read or edit): not tested with a second account |
| Cost | free | free | pay-per-use language model: about $0.007 per call without tools (8.6k input tokens measured); €0.37 for the 5 questions of section 7 (3 to 12 SQL queries each); the cost is at creation and at every change requested in chat: changing a filter or refreshing a story replays the SQL without calling the model (observed); over 24 h, 303 requests and 5.63M input tokens, €1.29 of a €5 monthly cap, tests included |
| Telemetry | usage statistics sent unless disabled | not measured | on by default (variable `POSTHOG_DISABLED=true` turns it off); the interface also reports statistics to its server |
| Chart types | those of 0.13.0 (heatmap, bubbles, bars, lines) | all | classic story: bars, stacked bars, lines, areas, pies, donut, scatter, no heatmap; custom story (beta): heatmap, shapes, maps, filters |
| Visual identity | shared theme `_brand.yml` | palettes recoloured in the XML | global theme (colours, fonts by CSS link, blocks, tables, series palette), applied to stories; name, logo and brand colour reserved to the Enterprise offer |
| Data refresh | not recorded | extract to republish (not recorded) | manual refresh of a story without a model call (observed); "Live story" option (replay the queries, send to the team) not tested |

## 7. Test plan for Nao and its Analytics agent

The benchmark is the project's table of control figures: an agent's answer is evaluated by its gap to these values, computed elsewhere in SQL.

**Prerequisites (corrected on 2026-11-29)**: Nao reads DuckDB locally (the `duckdb` type of its CLI, checked with `nao debug`): a cloud warehouse is not needed. Version tested: nao-core 0.4.9, installed with `pip` with the `duckdb` and `gemini` extras (absent from the base install). Nao's DuckDB is 1.x (`duckdb<2`): a file written by DuckDB 2.0 cannot be read ("version number 69, but only 64 to 68 are read"), so it has to be written with `storage_version 'v1.5.0'`. Open data only: schemas and table extracts go to the model provider.

**Social-policy questions**
1. Which are the 5 stations where Youth validate the most? Expected: Saint-Lazare 11,482,988, Châtelet 9,381,987, La Défense 9,232,960, Montparnasse 6,055,064, Gare de Lyon 5,670,008.
2. What share of validations is Solidarity over the year? Expected: 10.8% (240,306,125 of 2,231,384,058); Workers make 53.3%.
3. At Saint-Lazare, how many validations per day for Workers on a working day outside school holidays, and on a Saturday during school holidays? Expected: 166,608 and 86,679.
4. Do school holidays lower Youth ridership? Answer to compute before the test.
5. Is there an anomaly in the data? Expected: the ticket "Autres titres" at the end of the period. Out of 51 complete weeks, 47 are between 190,000 and 345,000 validations; the other 4 are the weeks of 2025-07-07 (361,715), 2026-05-25 (576,298), 2026-06-15 (1,054,478) and 2026-06-22 (1,594,224). The cause is not known.

**Other fields of application** (to show the approach is not tied to this dataset)
- On the same dataset: effect of a bridge day (the Ascension bridge, 2026-05-15, down 20.9% against the mean working day outside school holidays), comparison of modes (Metro, RER, Transilien).
- On another source (for example a table loaded into a cloud warehouse): not done here; it would need control figures known in advance. A Tableau Public workbook is public: use it on open data only.

**Criteria**: accuracy (gap to the benchmark), SQL visible and reviewable, project definitions respected (profile, complete week, day category), clear refusal when the data cannot answer, response time, cost, access governance, reproducibility.

**Results of 2026-11-29** (Nao chat, `gemini-3.6-flash`, paid tier, questions asked as written, without definitions or help). The figures of questions 1 to 3 and the volumes of question 5 were recomputed in DuckDB (identical, review of 2026-11-30); question 4 and the percentages of question 5 depend on the comparison baseline (see the table).

| Question | Agent's result | Verdict |
|---|---|---|
| 1. Top 5 stations for Youth | the 5 stations and the 5 totals of the benchmark (Saint-Lazare 11,482,988 first) | exact, 3 queries |
| 2. Share of Solidarity | 10.77% (240,306,125 of 2,231,384,058), split across the 5 profiles exact, monthly extremes exact (August 2025: 14.82%, June 2026: 9.46%) | exact, 5 queries |
| 3. Saint-Lazare, Workers | 166,608 (working day outside holidays) and 86,679 (Saturday in holidays), plus the neighbouring station (28,812 and 10,941) | exact, 10 queries |
| 4. Holidays and Youth | down 40.7% on weekdays (1,261,903 against 748,018, Monday to Friday), a larger drop than for the other profiles (recomputed: down 39.7% for Youth, down 22.5% for Workers, down 14.2% for Other, down 6.2% for Occasional, down 4.8% for Solidarity) | right; a different definition from the benchmark (down 39.7%, day categories without public holidays), same conclusion, 6 queries |
| 5. Anomaly | 538,609 validations without a zone, 26,769,155 under the ticket NON DEFINI, a drop of 52.7% on 2025-09-18 and a peak of 26.3% on 2026-06-21 (days confirmed: 3,569,578 validations on 09-18 against 7,515,693 the day before, 4,957,954 on 06-21; percentages not reproduced identically, the agent's comparison baseline is unknown: down 52.5% against the day before, up 22.3% against the previous Sunday), integrity checks exact | partial (the band that defines the expected anomaly, 190,000 to 345,000 validations per week, was fixed after looking at the data, and the agent reported other real anomalies, so this scoring is debatable): the expected anomaly of "Autres titres" (weeks of 05-25, 06-15 and 06-22 of 2026) is not found, and the causes given (strike, holiday) are hypotheses outside the data, 12 queries |

Other trials: a local 8-billion-parameter model (Qwen3, Ollama, 16k context) invented a table and columns (`validations`, `group`) and returned nothing; a free Google model produced 503, 504 and 429 errors, and the chat stayed blocked for several minutes (Nao retries 3 times on a 503); a second local model (`mistral-nemo`) was prepared but not tested. Reading: the agent reads the context files (columns and previews) by itself, finds the right columns and values (`profile`, `Solidarité`) and runs its SQL; quality depends first on the model chosen.

**Complete dashboard on Nao (2026-11-30)**: the three views (Network, Territory, Station) were rebuilt from one natural-language prompt per view, with the dashboard's visual identity, then assembled into a single custom story with three tabs (filters specific to each tab). Two prompts were needed for the assembly: the first produced the tabs but every chart showed errors ("Query … not found in chat …": the charts pointed to the queries of the original chats); the second made the agent re-run the queries in the story's own chat, after which no error appears on screen. Checks against DuckDB:
- Station: the heatmap legend for Saint-Lazare runs from 73,278 to 302,738, identical to DuckDB; the Workers bars on a working day outside holidays are at about 166,000 (read by eye, expected 166,608).
- Territory: the ranking of the 15 zones for Youth is in the same order as DuckDB (Saint-Lazare, Châtelet, La Défense first), Gare d'Austerlitz at 2,205,117 exact; 748 zones with validations (all 957 zones of `dim_zone` have coordinates), bubbles not counted on screen.
- Network: five school-holiday bands; final peak of the ticket "Autres titres" at about 1.6M (week of 2026-06-22, expected 1,594,224), read by eye.
After a layout correction prompt for Station (capture of 2026-11-30), the date label of the heatmap is whole, the "Autres" legend fits on one line and the bar-axis labels no longer overlap; some labels still touch the axis line and there is a large empty space under the bar chart. The heatmap figures (73,278 and 302,738) did not change. The monochrome scatter (shape = mode) and the threshold applied to the scatter only comply with the dbt Charts spec. In the SQL written by the agent for Territory, the threshold applies to the zone total across all profiles, as in the dbt Charts version (`territoire.yml`); the Tableau version differs (threshold on the chosen profiles).

**Limits observed**: the interface tests were unusable after a `pip` install (the JavaScript DuckDB engine was absent: Nao's package does not ship it and fetches it on demand when `nao test` runs a test with reference SQL; the exact error message was not recorded); `nao test` only compares against executed SQL (a question answered from memory fails); the generated context does not reuse the dbt descriptions (the day-category codes have to be guessed); total cost of €0.37 for the 5 questions (trials of the day included, not isolated per question: at most about €0.07 per question on average, hence about 65 questions of this complexity for €5 of credit); duration per question not recorded.

## 7 bis. Agent statements to check

While the dashboards were being built, the agent several times wrote something other than what was displayed or done:
- it announced a default filter (Saint-Lazare) that was not applied on opening in a classic story (observed four times);
- it wrote a "CARTO" credit for the basemap while the tiles came from Esri (corrected by a prompt);
- it announced a story "created successfully" while validation reported errors;
- it silently replaced the heatmap, which the classic story cannot draw;
- at assembly, it announced "no chart returns an error": this time correct on the captures, but only after the second prompt.
Rule kept: every statement of the agent is checked on screen and in the SQL, against an expected figure computed elsewhere.

## 7 ter. Governance, sharing and refresh (Nao, seen in the interface on 2026-11-30)

- Admin and User roles, user groups with functions, table access set per group.
- Sharing a story with the whole project or with people, read or edit; no test with a second account.
- Reserved to the Enterprise offer according to the interface: row-level and column-level security, model access, MCP server, budget, specific skills, branding (name, logo, colour).
- Refresh: manual refresh of a story without a model call (observed); "Live story" (replay the queries, send to the team) not tested.

## 8. Field implications

The method behind these findings is written in [METHOD.md](METHOD.md), with one example from this POC per step. What it means for a real analytics project:
- **What carries over**: the dbt conventions, the conservation tests, the expected-figure method, the comparison of tools against a benchmark.
- **What to adapt**: DuckDB becomes a cloud warehouse (syntax, read cost per query, not measured); the CSV files become sources loaded by an ingestion tool; the marts must be designed for display speed (measured here: a staging view that re-reads the CSV was about 20 to 30 times slower than the aggregated mart).
- **Security**: Tableau Public makes the workbook and the data public. Use it only on open data, as here.
- **To verify before proposing to replace a BI tool**: dbt Charts on a cloud warehouse, PDF export and accessibility of Nao, an existing semantic layer (Nao reads one, tested on 2026-12-25, see [SEMANTIC_LAYER.md](SEMANTIC_LAYER.md); dbt Charts: not tested), the cost of a dashboard on a cloud warehouse, adoption by business users.

## 9. Licences of the open data (practice in this project)

- Three of the four quarterly validation files and the stops-and-lines dataset are under ODbL; the other sources are under Licence Ouverte 2.0 (see [../NOTICE.md](../NOTICE.md)). For the ODbL ones: a notice on each view, the derived database made available under the same licence, the reproduction method offered (the dbt project and its README).
- Publishing on Tableau Public publishes an extract of the data, so the derived database is made available to the public: it has to be offered under the ODbL (see [../NOTICE.md](../NOTICE.md)), and the notice must be present on each dashboard.
- Not verified: the compatibility between the Licence Ouverte 2.0 and the ODbL (the text of the Licence Ouverte does not name the ODbL).

## 10. Not verified

- Nao: PDF export failed in 0.4.9 (probable cause read on 2026-12-05: `puppeteer-core` missing from the `pip` package, fixed in Nao's code on 2026-11-27 and released in 0.4.10; the latest release, 0.4.11, was not tested); filters of the offline HTML export not verified; accessibility not tested; "Live story" and sharing with a second account not tested; cost per story not isolated (the spend table lags by about 24 h); a model label "Gemini 3.8 Flash" seen in the interface remains unexplained; `mistral-nemo` not tested; the "DuckDB engine not installed" defect seen with the local model was not reproduced with Gemini; the results of the questions rely on a single model (`gemini-3.6-flash`) and a single run per question.
- Territory threshold in Nao: applies to the zone total across all profiles, like dbt Charts (checked in `territoire.yml`); Tableau applies it to the chosen profiles.
- dbt Charts on a cloud warehouse.
- Semantic layer: the dashboards of this POC read dbt marts, not a semantic layer. Nao was tested on one afterwards, on 2026-12-25 (see [SEMANTIC_LAYER.md](SEMANTIC_LAYER.md)); dbt Charts on such a layer: not tested.
- A single person built and tested, with a single account on Nao: adoption by business teams not assessed.
- The rendering of fonts for a reader of the published workbook.

## 11. Review of 2026-11-30

**Recomputed in DuckDB on the marts (read-only), identical to the text**: the volumes of section 1 (1,777,635, 957, 365 and 3,740 rows; 2,231,384,058 validations; 538,609 without a zone; 748 zones with validations); questions 1 to 3; the share of Solidarity and its monthly extremes (August 2025: 14.82%, June 2026: 9.46%); the benchmark of down 39.7% for question 4; the weeks and days of "Autres titres" in question 5; the ticket NON DEFINI; Gare d'Austerlitz; the total of 2025-12-31 (3,411,154).

**Checked in the project files (the PDFs, the CSV export and the dbt manifest are not shipped in this repository)**: 12 models, 2 seeds, 81 tests and 11 unit tests (dbt manifest, 106 in total; one test, of the control figures, was added afterwards: 82 and 107); Tableau builds (2024.3.0 declared by the workbook, 20263.26.1118.1554 in the metadata of the story PDF); nao-core 0.4.9 with `duckdb<2`; 86 MB for the fact table as CSV; 3 pages for each PDF; 23 findings on dbt Charts, 7 of them filed as issues (#187 to #193).

**Corrected**: question 5 no longer says "all exact" for the drop of 52.7% and the peak of 26.3%, which do not reproduce identically.

**Not re-verifiable from the files**: the official limits of Tableau Public (FAQ read on 2026-11-29), the observations of Nao's interface (roles, rights, sharing, Enterprise offer), the costs read at the provider, the number of queries per question. The full dbt build (106 results) could not be re-read at that time: `run_results.json` had been overwritten by a later command. It was rebuilt on 2026-12-05 in a temporary copy: 106 results, 105 successes, 1 known warning (107 and 106 once the test of the control figures was added). The dbt binary used then was 2.0.13 (the one installed locally), not the 2.0.12 of the project (2.0.12 is attested only by the files of 2026-11-29); a second cold run on 2.0.13 gave the same 106 results, and 107 with the control-figures test, measured on 2026-12-05.
