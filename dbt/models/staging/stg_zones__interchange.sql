-- Staging model for the interchange zones referential (Île-de-France Mobilités).
-- Grain: 1 row = 1 zone (ZdCId, unique, measured on the 2026-11-22 copy).
-- Typing and renaming only: no filter, so the 137 zones outside the 8
-- Île-de-France departments stay here and are dealt with downstream.
--
-- Choices:
--   - ZdCPostalRegion holds the INSEE code of the commune (5 characters), not
--     a postal code: the department is its first two characters;
--   - coordinates stay in Lambert 93 (EPSG:2154, metres): the conversion to
--     latitude and longitude is done in dim_zone, with the spatial extension.

with source as (

    select * from {{ source('zones', 'interchange') }}

),

renamed as (

    select
        cast(zdcid as bigint) as zone_id,
        zdcname as zone_name,
        zdctype as zone_type,
        zdctown as town,
        zdcpostalregion as insee_code,
        left(zdcpostalregion, 2) as department,
        cast(zdcxepsg2154 as double) as x_lambert93,
        cast(zdcyepsg2154 as double) as y_lambert93

    from source

)

select * from renamed
