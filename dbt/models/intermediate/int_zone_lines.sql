-- Intermediate model: the non-bus lines serving each interchange zone.
-- Grain: 1 row = 1 (zone, line) pair. The relations file links a zone to its
-- stops; the stop-lines file links a stop to its lines. A reference stop id
-- (ArRId) is matched only with reference stops, a stop area id (ZdAId) only
-- with stop areas: the two numbering systems are never mixed.
-- Bus lines are left out: more than 1,500 of them serve the rail zones and would
-- drown the tooltip. The network is the one of the 2026-11-29 extraction.

with relations as (

    select zone_id, stop_area_id, reference_stop_id
    from {{ ref('stg_zone_relations__relations') }}

),

line_stops as (

    select line_id, line_short_name, transport_mode, stop_kind, stop_key
    from {{ ref('stg_stop_lines__line_stops') }}
    where transport_mode <> 'Bus'

),

through_reference_stops as (

    select
        relations.zone_id,
        line_stops.line_id,
        line_stops.line_short_name,
        line_stops.transport_mode

    from relations
    inner join line_stops
        on line_stops.stop_kind = 'reference_stop'
        and line_stops.stop_key = relations.reference_stop_id

),

through_stop_areas as (

    select
        relations.zone_id,
        line_stops.line_id,
        line_stops.line_short_name,
        line_stops.transport_mode

    from relations
    inner join line_stops
        on line_stops.stop_kind = 'stop_area'
        and line_stops.stop_key = relations.stop_area_id

)

select * from through_reference_stops
union
select * from through_stop_areas
