-- Aggregate for the territory view: validations by zone and profile over the
-- whole period (2025-07-01 to 2026-06-30). Grain: 1 row = 1 zone x profile.
-- Shares (of a profile, of the week-end) are computed in the chart queries, so a
-- profile filter changes them correctly. Rows without zone are left out: they
-- cannot be put on a map.

select
    zone_id,
    profile,
    sum(validation_count) as validation_count

from {{ ref('fct_validation_daily') }}
where zone_id is not null
group by zone_id, profile
