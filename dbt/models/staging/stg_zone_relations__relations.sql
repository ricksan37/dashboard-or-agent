-- Staging model for the relations between interchange zones and stops
-- (Île-de-France Mobilités, "Référentiel des arrêts : Relations").
-- Grain: 1 row = 1 row of the file (49,995 rows on the 2026-11-29 extraction).
-- Typing and renaming only. Only the three ids needed to reach the lines are
-- kept; the stop ids stay text because they are matched with text ids.

with source as (

    select * from {{ source('zone_relations', 'relations') }}

),

renamed as (

    select
        cast(zdcid as bigint) as zone_id,
        zdaid as stop_area_id,
        arrid as reference_stop_id

    from source

)

select * from renamed
