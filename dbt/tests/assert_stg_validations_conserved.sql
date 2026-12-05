-- Singular test: the staging layer keeps every row, every validation and every
-- day of the four raw files. Control figures measured with the DuckDB command
-- line on the raw files (see dbt/MODEL_PLAN.md) and re-measured by dbt on
-- 2026-11-28.
--
-- "is distinct from" rather than "!=": a NULL total (a column that failed to
-- cast) must fail the test, not pass it silently.
-- dbt contract: 0 rows = pass, >= 1 row = fail.

select 'row count' as check_name, count(*) as actual, 1871436 as expected
from {{ ref('stg_validations__daily') }}
having count(*) is distinct from 1871436

union all

select 'validation total', sum(validation_count), 2231384058
from {{ ref('stg_validations__daily') }}
having sum(validation_count) is distinct from 2231384058

union all

select 'distinct days', count(distinct day), 365
from {{ ref('stg_validations__daily') }}
having count(distinct day) is distinct from 365
