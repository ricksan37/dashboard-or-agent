-- Fails when validations are attached to a zone that is not in dim_zone: the
-- perimeter rule would then lose validations on the map. A NULL zone_id (the
-- "Inconnu" station) is expected and stays out of the check.

select
    resolved.zone_id,
    sum(resolved.validation_count) as validation_total

from {{ ref('int_validations_resolved') }} as resolved
left join {{ ref('dim_zone') }} as dim_zone
    on resolved.zone_id = dim_zone.zone_id
where resolved.zone_id is not null
    and dim_zone.zone_id is null
group by resolved.zone_id
