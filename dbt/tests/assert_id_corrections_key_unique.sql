-- Fails when two lines of the seed share the same key (zone_id, stop_label).
-- A duplicated key would duplicate validation rows in int_validations_resolved
-- and break the conservation of the total. zone_id can be NULL (Aéroport
-- d'Orly): group by treats the NULLs as one group, which is what we want.

select
    zone_id,
    stop_label,
    count(*) as line_count

from {{ ref('seed_id_corrections') }}
group by zone_id, stop_label
having count(*) > 1
