-- Fails when a mart no longer matches the control figures computed from the
-- source files before the models were built (see docs/METHOD.md, step 1).
-- The figures belong to the snapshot of the four quarterly files
-- (2025-07-01 to 2026-06-30) read on 2026-11-22: a different extraction of the
-- sources is expected to fail here, which is the point.

with measured as (

    select 'fct_validation_daily rows' as check_name, count(*) as measured_value
    from {{ ref('fct_validation_daily') }}

    union all

    select 'fct_validation_daily validations', sum(validation_count)
    from {{ ref('fct_validation_daily') }}

    union all

    select 'fct_validation_daily validations without zone', sum(validation_count)
    from {{ ref('fct_validation_daily') }}
    where zone_id is null

    union all

    select 'dim_zone rows', count(*) from {{ ref('dim_zone') }}

    union all

    select 'dim_day rows', count(*) from {{ ref('dim_day') }}

    union all

    select 'agg_zone_profile rows', count(*) from {{ ref('agg_zone_profile') }}

),

expected as (

    select 'fct_validation_daily rows' as check_name, 1777635 as expected_value
    union all select 'fct_validation_daily validations', 2231384058
    union all select 'fct_validation_daily validations without zone', 538609
    union all select 'dim_zone rows', 957
    union all select 'dim_day rows', 365
    union all select 'agg_zone_profile rows', 3740

)

select
    expected.check_name,
    expected.expected_value,
    measured.measured_value

from expected
left join measured using (check_name)
where measured.measured_value is distinct from expected.expected_value
