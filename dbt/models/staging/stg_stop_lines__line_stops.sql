-- Staging model for the lines serving each stop (Île-de-France Mobilités,
-- "Arrêts et lignes associées", built from the GTFS).
-- Grain: 1 row = 1 (line, stop) pair, 74,748 rows on the 2026-11-29 extraction
-- (the pair is unique, measured). It is the network as of that date.
--
-- Choices:
--   - the "IDFM:" prefix of the ids is removed, and the stop id is split in
--     two kinds: "IDFM:monomodalStopPlace:<id>" is a stop area (ZdAId), the
--     other "IDFM:<id>" is a reference stop (ArRId). Matching a stop area id
--     with a reference stop id would risk a coincidence between two numbering
--     systems, so the kind is kept and used in the join;
--   - the mode keeps the producer's values (Bus, Metro, Tramway, RapidTransit
--     for the RER, LocalTrain for the Transilien, regionalRail for the TER,
--     RailShuttle, CableWay, Funicular).

with source as (

    select * from {{ source('stop_lines', 'line_stops') }}

),

renamed as (

    select
        regexp_replace(route_id, '^IDFM:', '') as line_id,
        shortname as line_short_name,
        mode as transport_mode,
        case
            when stop_id like 'IDFM:monomodalStopPlace:%' then 'stop_area'
            else 'reference_stop'
        end as stop_kind,
        regexp_replace(stop_id, '^IDFM:(monomodalStopPlace:)?', '') as stop_key

    from source

)

select * from renamed
