-- Fails when the number of days per category differs from the reference
-- computed independently with the DuckDB command line on the raw files
-- (2026-11-29): 64 DIJFP, 175 JOHV, 75 JOVS, 31 SAHV and 20 SAVS, 365 days from
-- 2025-07-01 to 2026-06-30. When a quarter is added, this reference must be
-- recomputed, and the failure is the signal.

with reference as (

    select * from (values
        ('DIJFP', 64),
        ('JOHV', 175),
        ('JOVS', 75),
        ('SAHV', 31),
        ('SAVS', 20)
    ) as t(day_category, expected_days)

),

actual as (

    select day_category, count(*) as actual_days
    from {{ ref('dim_day') }}
    group by day_category

)

select
    coalesce(reference.day_category, actual.day_category) as day_category,
    reference.expected_days,
    actual.actual_days

from reference
full outer join actual
    on reference.day_category = actual.day_category
where reference.expected_days is distinct from actual.actual_days
