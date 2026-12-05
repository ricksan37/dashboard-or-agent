-- Fails when a metro zone is matched with a RER, Transilien or TER line. None
-- is expected (measured on 2026-11-29): the referential types a zone by its
-- strongest mode, rail above metro. A hit would reveal a stop id matched by
-- coincidence between two numbering systems.

select
    zones.zone_id,
    zone_lines.line_short_name,
    zone_lines.transport_mode

from {{ ref('int_zone_lines') }} as zone_lines
inner join {{ ref('stg_zones__interchange') }} as zones
    on zone_lines.zone_id = zones.zone_id
where zones.zone_type = 'metroStation'
    and zone_lines.transport_mode in ('RapidTransit', 'LocalTrain', 'regionalRail')
