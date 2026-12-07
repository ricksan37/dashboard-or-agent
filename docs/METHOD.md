# Method: testing a dashboard, as code or by agent, against known figures

This is the part of the repository meant to be replicated. The results of the proof of concept (POC) are in [FINDINGS.md](FINDINGS.md); the method is written to be reused on other datasets and tools, but it was only exercised here, on one dataset and one person's work.

**The question the method answers**: can a classic BI dashboard be replaced by a dashboard defined as code and by a natural-language analytics agent, and how do you know, in figures, whether it can?

**The idea in one line**: before looking at any screen, write down the figure you expect, computed independently. Every tool, model and answer is then judged by its gap to that figure, never by how convincing it looks.

Each rule below gives the rule, why it exists, one example from this POC, and what it implies in the field. The POC used the Île-de-France rail validations (open data); the examples are only illustrations.

## The workflow in nine steps

### 1. Write the benchmark before building anything

**Rule.** Build a table of control figures from the source files alone (row counts, totals, a few business answers), with the query that produced each one. Nothing downstream is accepted until it reproduces them.

**Why.** Without a figure fixed in advance, a plausible chart cannot be told from a correct one.

**POC example.** One quarter holds 480,645 rows and 589,213,134 validations; the four quarters hold 1,871,436 rows, 2,231,384,058 validations and 365 days with no gap. Business answers were fixed too: the five stations where Youth validate the most (Saint-Lazare first, 11,482,988), the share of Solidarity fares (10.8%).

**Implication in the field.** Ask the business owner for three or four figures they already trust (last closed month, a headcount, a revenue line). Those are your benchmark. If nobody has any, that is the first finding.

### 2. One expected figure per step

**Rule.** Every step (load, clean, join, aggregate, display) states the figure it must produce before it runs. If the result differs, stop and find out why. Do not continue "to see".

**Why.** Errors compound silently; a gap found at step 7 is hard to attribute.

**POC example.** The total of 2025-12-31 was expected at 3,411,154. A period that stopped on 12-30 missed exactly that amount and was caught at that step, not in a chart. A threshold stuck at a maximum bound emptied a chart; comparing with the expected figure found it.

**Implication in the field.** Write the expected figure in the ticket or the pull request before running. A reviewer can then check the gap in ten seconds.

### 3. Staging renames and types, nothing else

**Rule.** The staging layer only renames columns and casts types, explicitly. Business logic starts in the layer above.

**Why.** Source files drift (a column changes type or name from one quarter to the next). Explicit casts make the drift fail loudly.

**POC example.** The four quarterly files have identical headers but not identical value formats (a trailing `.0` on some columns of one quarter); each cast is written out in `stg_validations__daily`.

**Implication in the field.** When a source is a loading tool (an ingestion tool) instead of files, keep the same layer: the tool changes, the contract does not.

### 4. Test conservation, then explain every gap

**Rule.** Add a test that the total (rows and measure) is identical before and after each model. A remaining gap is explained in writing and given `severity: warn` with the reason in the test file; it is never removed silently.

**Why.** Joins and deduplications lose or duplicate rows without any error.

**POC example.** `assert_int_validations_resolved_conserved`, `assert_fct_validation_daily_conserved` and `assert_agg_zone_profile_consistent` compare totals across layers. 538,609 validations have no zone (0.024%, a 99.98% match): they stay in the totals under a NULL zone and are absent from the maps, and this is documented. The one warning of the run (2008-05-01 appears twice in the public-holiday file, outside the study period) is justified where it is declared.

**Implication in the field.** "The total matches" is the sentence a finance or ops reader needs. Without it, every later disagreement starts as a data-quality argument.

### 5. Ambiguous keys go in a seed, with a reason column

**Rule.** Corrections written by hand live in a seed, keyed by the pair that is really unique (identifier and label), each row carrying the reason for the correction (identical codes, or name only: hypothesis).

**Why.** An identifier shared by two things silently merges them. A correction without a reason cannot be reviewed.

**POC example.** Identifier 74000 is shared by two stations (La Chapelle and Magenta); the correction is keyed on identifier and label together.

**Implication in the field.** Master data is full of these (customer ids reused, codes recycled). A seed with a reason column is also the document you hand to the data owner to settle.

### 6. State the grain of every fact table, and test it

**Rule.** Write the grain in the model description ("1 row = 1 day × zone × ticket type") and let a test fail if it changes. Say what the grain is not.

**Why.** A dashboard built on the wrong grain double counts without any visible error.

**POC example.** The grain is day × zone × ticket type (1,777,635 rows), not day × zone × profile (1,302,728 rows). The profile is a property read from the ticket type. An early plan had the wrong grain, which is why the model plan was rewritten.

**Implication in the field.** Ask "one row is what?" in the first review. It is the cheapest question in analytics engineering.

### 7. Recompute independently at each reading of a visualisation tool

**Rule.** The visualisation tool is never the benchmark. For each chart, recompute the displayed figure with a separate query on the marts (here the DuckDB command line, read-only) and compare.

**Why.** Each tool applies its own filter order, rounding and defaults.

**POC example.** In Tableau Public, a "Top N" ranking and the other dimension filters sit at the same level of the order of operations, so a ranking can ignore the chosen profile unless those filters are put in the context (what was done here from the start; the failure without context was not reproduced). A threshold computed with a `FIXED` calculation applied to the chosen profiles, not to the zone total: a gap against the dbt Charts version, documented. In Nao, the threshold applied to the zone total across all profiles, as in the dbt Charts version (`territoire.yml`): only the Tableau version differs.

**Implication in the field.** When two BI tools show different totals, the gap was, in this POC, a scope or a bound rather than a wrong calculation. Say which one, with a figure.

### 8. Test an agent with questions whose answers you already know

**Rule.** Write the questions as a business user would, ask them as written (no definitions, no help), and score the answer by its gap to the benchmark, together with the visible SQL, the number of queries and the cost. Use a few questions with a known answer, one whose answer you compute before the test, and one that asks about an anomaly.

**Why.** An agent can be fluent and wrong. Scoring against a fixed figure removes the impression.

**POC example.** Five questions (kept in French in [nao/tests](../nao/tests) with an English translation in a comment). Three were exact to the unit (top five stations, share of Solidarity, Saint-Lazare at 166,608 and 86,679). One was right under a different definition than the benchmark (down 40.7% against down 39.7%, same conclusion). One missed the expected anomaly and gave causes that are hypotheses outside the data.

**Implication in the field.** Re-run the same questions at every model or context change: they are your regression test for the agent. Record the model, the date and the cost next to the score.

### 9. Check every statement the agent makes about its own work

**Rule.** An agent's description of what it did is a claim, not a result. Check it on screen and in the SQL, against the expected figure.

**Why.** Several statements in this POC differed from what was displayed.

**POC example.** The agent announced a default filter that was not applied on opening (four times); wrote a "CARTO" credit while the tiles came from Esri; said a story was "created successfully" while validation reported errors; replaced a heatmap it could not draw without saying so.

**Implication in the field.** Put a human or a test between the agent and anything that reaches a business reader.

## Cross-cutting rules

**Decisions as lettered options, with cost and recommendation.** Every real choice (a tool, a scope, a known limit) is written as options A, B, C with a cost and a recommendation, so the decision and its reason survive. POC example: for the zone Bercy, which serves metro lines 6 and 14 and TER trains and is classified "Autre ferroviaire" by the IDFM referential, option A (document it as a known limit, 0.35% of validations, no model change) was chosen over changing the model.

**A figure gap between two tools is a decision nobody made.** Record it in a gap table: subject, version of each tool, question to settle, who settles it. Reconcile before certifying; a figure noted without its date, period and filter is worthless the next day.

**One copy per version when a file is edited by hand.** Never rewrite the original. A Tableau `.twb` workbook is XML and can be edited as code, but only a copy, with its line endings kept, and the rendering is only checked by opening it.

**Check the documentation before calling a tool's behavior a defect.** Before writing "wrong" in a finding or filing an issue, search the tool's documentation for that behavior, and ask the maintainers if the page is silent. POC example: a heatmap drew the weekdays as 3, 4, 5, 6, 7, 1, 2 and the first write-up called the order "wrong". The maintainers answered that heatmap axes follow the query's row order, which their documentation states, and that `sort` forces the order wanted. The note was corrected; none of the filed issues was about it.

**Say what was not verified.** The findings document ends with a list of things not checked. A claim you cannot back is worse than a gap you declare.

## Benchmark table template

Copy this table at the start of a project and fill it before building.

| # | Check | Expected | Query or source | Step | Measured | Gap | Explained by |
|---|---|---|---|---|---|---|---|
| 1 | Rows in the source | | | load | | | |
| 2 | Total of the main measure | | | load | | | |
| 3 | Rows and total after staging | | | staging | | | |
| 4 | Rows and total after the fact table | | | marts | | | |
| 5 | Share of rows matched to the dimension | | | join | | | |
| 6 | Business answer 1 (known to the owner) | | | display | | | |
| 7 | Business answer 2 | | | display | | | |
| 8 | Agent question 1 (as asked) | | | agent | | | |

The filled table of this POC is in the first and seventh sections of [FINDINGS.md](FINDINGS.md).
