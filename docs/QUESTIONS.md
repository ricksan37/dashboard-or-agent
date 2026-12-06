# Ten questions put to Nao, and what a recomputation found

Written on 2026-12-06. This complements section 7 of [FINDINGS.md](FINDINGS.md), which tests Nao on five questions with figures known in advance. Here the questions are open: where and when to target an action for young and solidarity travellers, then what an analytics agent brings beyond a dashboard.

Setup: Nao 0.4.9 (nao-core, Gemini) in the custom story "Validations sur le réseau ferré francilien", on the same marts as the other two versions (`fct_validation_daily`, `dim_zone`, `dim_day`, `agg_zone_profile`). The questions were asked in French, one run each. Every answer was then recomputed in DuckDB, read-only, with the same definitions as the SQL the agent displays: the script is [nao/verify_questions.sql](../nao/verify_questions.sql). Profile names keep their French labels (Jeunes, Actifs, Occasionnels, Solidarité, Autres).

## Result: 8 of 10 answers match, 2 need a second look

| # | Question (summary) | Nao's answer | Recomputed | Verdict |
|---|---|---|---|---|
| 1 | Which department has the highest Solidarité share? | Seine-Saint-Denis, 19.30% (41,227,277 of 213,652,699) | same | exact |
| 2 | Outside Paris, which stations have the highest Jeunes share (over 1M validations)? | Villetaneuse Université 45.63%, Nanterre Université 41.32% | same | exact |
| 3 | Which weekday and month concentrate the most Jeunes validations? | Friday (59,128,351), March 2026 (34,633,737) | same | exact |
| 4 | During the Toussaint holidays, by how much do Jeunes fall per working day, compared with Actifs? | Jeunes down 20.6%, Actifs down 6.2% (October before the holidays as baseline) | same; a second baseline ("162 days") gives down 18.3% with 175 days, not 18.1% | exact, secondary baseline not reproduced |
| 5 | Five stations for a campaign towards solidarity travellers | Gare du Nord, Saint-Denis, Garges - Sarcelles, La Courneuve, Juvisy; 15.1M Solidarité validations | table identical; the "23.6% on average" is a simple mean of five percentages, the weighted share is 18.7% | figures exact, summary misleading |
| 6 | How many stations reach half of the Jeunes validations? | 112 of 748 (50.01%); top 3: 8.41% | same | exact |
| 7 | Which days deviate more than 20% from the mean of their weekday? | 50 days (31 in summer) | 50 days; 2026-05-15 (Ascension bridge) is at down 12.8%, correctly absent | list exact, explanations not from the data |
| 8 | Which station has the profile mix closest to La Défense, and the most opposite? | Malakoff - Rue Étienne Dolet (distance 0.49); Funiculaire de Montmartre (49.96) | closest confirmed; very low-volume stations are farther (for instance Dourdan la Forêt, about 30,000 validations) | closest exact, farthest valid only above a volume threshold that is not displayed |
| 9 | What can these data not say about young travellers? | exact age, hours, origin and destination, purpose, buses and other modes, fraud | consistent with the known limits of the data set | consistent |
| 10 | Five figures for elected officials | Jeunes 16%, 100% Imagine R, 41% drop in holidays, Villetaneuse 46%, weekend down 39% | 16.05%; 100%; 39.7% to 40.7% depending on the definition; 45.63%; 39.2% | exact, except "41%" (about 40%) |

## What went wrong, and how it showed

- **Question 5, the mean.** The five rows are right (14.44%, 26.28%, 29.60%, 30.48%, 17.33%). The sentence that sums them up is not: a simple mean gives every station the same weight, whatever its traffic. Weighted by validations, the share is 18.7%, not 23.6%. The displayed SQL is what makes it visible.
- **Question 8, the threshold.** The farthest station is only the farthest among stations above a volume threshold that the answer does not show. Without it, the result cannot be reproduced.
- **Question 7, the causes.** The list of 50 days is exact. The reasons given (a strike, a national holiday, a marathon) come from the model's general knowledge, not from the data. They are hypotheses.
- **Question 4, the baseline.** The main figures are exact; a secondary comparison on "162 days" could not be reproduced (175 days of the same category in the data).

## What this shows

- Numerical answers can be checked in a few minutes, because the agent displays its SQL, and in question 2 a cross-check query on `agg_zone_profile`.
- A wrong summary can sit on top of correct figures (question 5). Reading the table is not enough; the sentence has to be recomputed too.
- Question 9 is the best test of caution: the agent states the limits of the data itself.
- One run per question, one model, one dataset: this is an observation, not a benchmark.

## Screenshots

Screens of the Nao story, 2026-12-06. Like the other screenshots of this repository, they are not under the MIT licence (see [NOTICE.md](../NOTICE.md)).

![Question 2: the SQL, and the cross-check query on agg_zone_profile](images/nao_q02_sql_check.png)

![Question 4: Toussaint holidays, Jeunes against Actifs](images/nao_q04_toussaint.png)

![Question 5: the five stations and their Solidarité share](images/nao_q05_five_stations.png)

![Question 7: the 50 atypical days, with the explanations the model added](images/nao_q07_atypical_days.png)

![Question 9: what the data cannot answer](images/nao_q09_limits.png)

![Question 10: five figures for an elected official, with the "41%" that recomputes to about 40%](images/nao_q10_elected_official.png)
