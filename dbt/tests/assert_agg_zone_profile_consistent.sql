-- Fails, with the name of the failed check, when the zone aggregate drifts
-- from the fact table: a different total, or a (zone, profile) twice.

with fct_total as (

    select sum(validation_count) as validation_total
    from {{ ref('fct_validation_daily') }}
    where zone_id is not null

),

agg_total as (

    select sum(validation_count) as validation_total
    from {{ ref('agg_zone_profile') }}

)

select
    'total differs from fct_validation_daily' as failed_check,
    cast(agg_total.validation_total as varchar) as detail
from fct_total
cross join agg_total
where fct_total.validation_total is distinct from agg_total.validation_total

union all

select
    'zone and profile appear twice' as failed_check,
    cast(zone_id as varchar) || ' ' || profile as detail
from {{ ref('agg_zone_profile') }}
group by zone_id, profile
having count(*) > 1
