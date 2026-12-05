-- Fails when validations of the rail network land on a bus or lift zone.
-- Guard born from GRESILLONS: in 2025 its id 72219 was valid but is the bus
-- stop Caboeufs in the zones reference, so 766,322 validations were attached
-- to the wrong zone without any error. seed_id_corrections fixes it.

select
    resolved.zone_id,
    zones.zone_name,
    zones.zone_type,
    sum(resolved.validation_count) as validation_total

from {{ ref('int_validations_resolved') }} as resolved
inner join {{ ref('stg_zones__interchange') }} as zones
    on resolved.zone_id = zones.zone_id
where zones.zone_type in ('onstreetBus', 'liftStation')
group by resolved.zone_id, zones.zone_name, zones.zone_type
