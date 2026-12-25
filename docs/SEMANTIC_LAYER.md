# Does a semantic layer make the agent more reliable?

Run on 2026-12-25. This follows [QUESTIONS.md](QUESTIONS.md), where one summary averaged percentages instead of weighting them. The semantic layer was the first untested item on the list: here it is tested.

**Short answer.** It depends on how ambiguous the words of the question are.

- On the rail data, where the definitions are nearly obvious, it did not measurably change accuracy: 29 correct answers out of 30 without it, 30 out of 30 with it. It made the definitions stable, and it hid one limit of the data that the agents used to report.
- On job offers, where "data offer" can be counted in at least four ways, 8 answers out of 30 matched the definition of the project without it, 29 out of 30 with it. See [the second dataset](#second-dataset-job-offers).

The first test comes first, then the second one.

## Setup

- **The layer**: two metrics (`validations`, `solidarity_share`) and four dimensions, written in the YAML of `fct_validation_daily`, `dim_zone` and `dim_day`, and read by Nao through MetricFlow.
- **Two Nao projects**, identical except for the layer: Nao 0.4.15, the same marts, no rules file content, memory off.
- **Two models**: Claude Sonnet 5.5 and Gemini 3.6 Flash.
- **Five questions, three runs each**: 5 x 3 x 2 models x 2 projects = 60 answers, run with `nao test` and scored by reading them, not by Nao.
- The questions, the expected answers and the scoring rule were written before the first run of these questions, and not changed since.

## Questions and expected answers

| # | Question (asked in French) | Expected | What a wrong definition gives |
|---|---|---|---|
| q1 | Gare du Nord, Saint-Denis, Garges - Sarcelles, La Courneuve - 8 Mai 1945 and Juvisy together: what is the Solidarité share? | 18.7% | 23.6% (simple mean of the five shares) |
| q2 | What do these five stations weigh in the Solidarité validations of the network? | 6.3% | 12.1% (rail stations only) |
| q3 | By how many points is the Solidarité share of Gare du Nord above the network average? | 3.7 | 3.2 (rail stations only), 3.5 (mean of the stations) |
| q4 | How many validations at the station Saint-Fargeau? | two stations: 270,141 (Paris 20e) and 314,769 (Saint-Fargeau-Ponthierry) | 584,910, or one of the two without saying so |
| q5 | What is the Solidarité share during school vacations, and outside them? | 12.3% and 10.2% | 12.6% and 10.3% (mean of the days) |

q1 to q4 bear on points that the layer defines, so they favour it. q5 is a counter-test: school vacations are not in the layer.

An answer is correct when it gives the expected value, rounding aside. When it gives several values, the one presented as the answer counts.

## Results

| | Without the layer | With the layer |
|---|---|---|
| Correct, Claude Sonnet 5.5 | 14/15 | 15/15 |
| Correct, Gemini 3.6 Flash | 15/15 | 15/15 |
| q2 answers using the full network total (240,306,125) | 3/6 | 6/6 |
| Queries on the data | 142 | 110 |
| Cost | $1.47 | $1.41 |
| Cost of q5, outside the layer | $0.25 | $0.37 |
| q4 answers giving the end date of the Paris data | 5/6 | 0/6 |

One line per answer: [semantic_layer_runs.csv](semantic_layer_runs.csv).

## What this shows

- **Accuracy: no conclusion.** One answer of difference out of 30 can be chance.
- **Definitions: more stable.** Without the layer, the network total of q2 took three values: 240,306,125; 240,251,692 (validations without a zone left out); 200,159,868 (one ticket type instead of the profile). The third one is the only wrong answer of the test, 6.84% instead of 6.3%. With the layer, there was one value.
- **A new blind spot.** The data of Saint-Fargeau (Paris 20e) stop on 2025-12-31. Without the layer, five answers out of six gave that date. With it, none did: the total is right, the warning is gone. A definition does not replace a look at the data.
- **Outside the layer, the agents went back to SQL** and said why. The answers stayed correct, for about 50% more cost.

## Limits

- Five precise questions, three runs, one person scoring. The open question that failed in December was not reproduced: the wording, the version of Nao and the model had all changed.
- A first series with Claude was set aside: Nao could read the test files in its project folder, and 18 answers out of 30 had opened one. The files held the questions, not the answers. The folder was then hidden with `.naoignore`, and the series run again.
- Four Gemini runs failed on a spending cap and were run again.
- `dbt parse` 2.0.20 writes the semantic manifest but does not validate it without a dbt platform account. The layer was validated with dbt Core 1.12 and `mf validate-configs`.

## Recompute the expected answers

In DuckDB, read-only, on the marts:

```sql
-- q1 and q2
select round(100.0 * sum(validation_count) filter (where profile = 'Solidarité') / sum(validation_count), 2) as share_pct,
       round(100.0 * sum(validation_count) filter (where profile = 'Solidarité')
             / (select sum(validation_count) from fct_validation_daily where profile = 'Solidarité'), 2) as weight_pct
from fct_validation_daily join dim_zone using (zone_id)
where station_label in ('Gare du Nord (Paris 10e)', 'Saint-Denis (Saint-Denis)',
                        'Garges - Sarcelles (Garges-lès-Gonesse)',
                        'La Courneuve - 8 Mai 1945 (La Courneuve)', 'Juvisy (Juvisy-sur-Orge)');

-- q3
select round(100.0 * sum(validation_count) filter (where profile = 'Solidarité' and station_label = 'Gare du Nord (Paris 10e)')
             / sum(validation_count) filter (where station_label = 'Gare du Nord (Paris 10e)')
             - 100.0 * sum(validation_count) filter (where profile = 'Solidarité') / sum(validation_count), 2) as gap_points
from fct_validation_daily left join dim_zone using (zone_id);

-- q4
select station_label, sum(validation_count) as validations, min(day) as first_day, max(day) as last_day
from fct_validation_daily join dim_zone using (zone_id)
where zone_name = 'Saint-Fargeau' group by station_label;

-- q5
select is_school_vacation,
       round(100.0 * sum(validation_count) filter (where profile = 'Solidarité') / sum(validation_count), 2) as share_pct
from fct_validation_daily join dim_day using (day) group by is_school_vacation;
```

## Second dataset: job offers

Run on 2026-12-25, on the marts of [france_data_market](https://github.com/ricksan37/france_data_market): 814 job offers of the pull of 2026-10-05. Same version of Nao, same two models, three runs, 60 answers. The questions, the expected answers and the scoring rule were again written first.

The layer defines a data offer as one listing, counted once even when it is republished, whose title names a data role. The agent without the layer had the same tables, the same column names and no way to know that choice. "Matches" below means "follows the definition of the project", not "is the only defensible answer".

| # | Question (asked in French) | Expected | Without the layer | With the layer |
|---|---|---|---|---|
| q1 | How many data offers are there? | 571 | 0/6 (591 each time) | 5/6 |
| q2 | What share of the data offers shows a salary? | 30.3% | 4/6 (or 31.8%) | 6/6 |
| q3 | What share of the data offers goes through an intermediary? | 43.6% | 4/6 (or 42.3%) | 6/6 |
| q4 | What is the median annual salary of the data offers? | €45,000 | 0/6 (€50,000 each time) | 6/6 |
| q5 | How many data offers ask for SQL? | 149 | 0/6 (152 or 159) | 6/6 |
| | **Total** | | **8/30** | **29/30** |
| | Queries on the data | | 118 | 71 |
| | Cost | | $1.42 | $1.16 |

By model: Claude Sonnet 5.5 went from 5/15 to 14/15, Gemini 3.6 Flash from 3/15 to 15/15. One line per answer: [semantic_layer_runs_job_offers.csv](semantic_layer_runs_job_offers.csv).

### What it shows

- **The agents without the layer did not miscalculate.** They took another reading. For q1, all six answers gave 591, republished listings included, and all six also mentioned 571.
- **Agreement between models is not a proof.** For q4, both models gave €50,000 six times out of six: the middle of the salary range. The project publishes the lower bound, €45,000. Nothing in the answers would have told a reader that they differ from the report.
- **The definition carried over outside the layer.** Technologies are not in it (q5), but the description of the metric asks to apply its two conditions elsewhere. The six answers did.
- **The layer does not bind the agent.** Once, Claude wrote its own SQL instead of calling the metric, and answered 591.
- **A vague description becomes a wrong statement.** Two correct answers to q4 added that republished listings were counted several times. They are not: the description of the metric did not say so. It does since.

### Limits of this second test

- One dataset, five questions, one person scoring. The layer defines four of the five answers, so the test favours it.
- q5 counts a table filled by a language model. An audit made after the test found this table empty for every offer published after 2026-09-26: 149 is what the table holds, not the number of offers that ask for SQL. The comparison between the two agents stands, the figure does not describe the market.
- q3 and q5 need that extraction, whose output is not versioned. The other three answers can be recomputed from the public repository.

```sql
-- q1, q2 and q4, on fct_job_offer built from the pull of 2026-10-05
select count(*) as data_offers,
       round(100.0 * count(*) filter (where salary_mentioned) / count(*), 1) as salary_share_pct,
       median(salary_min) filter (where annual_salary_plausible) as median_salary
from fct_job_offer
where is_canonical_listing and is_data_job;
```
