# Does a semantic layer make the agent more reliable?

Run on 2026-12-25. This follows [QUESTIONS.md](QUESTIONS.md), where one summary averaged percentages instead of weighting them. The semantic layer was the first untested item on the list: here it is tested.

**Short answer.** On this dataset, it did not measurably change accuracy: 29 correct answers out of 30 without it, 30 out of 30 with it. It made the definitions stable, and it hid one limit of the data that the agents used to report.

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

- One dataset, five precise questions, three runs, one person scoring. The open question that failed in December was not reproduced: the wording, the version of Nao and the model had all changed.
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
