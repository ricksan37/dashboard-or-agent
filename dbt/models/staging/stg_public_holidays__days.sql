-- Staging model for the public holidays of metropolitan France (Etalab, "Jours
-- fériés en France").
-- Grain: 1 row = 1 public holiday (286 rows, 2006 to 2031). Typing and
-- renaming only. The zone column ("Métropole" on every row) is not kept.

with source as (

    select * from {{ source('public_holidays', 'days') }}

),

renamed as (

    select
        cast("date" as date) as holiday_date,
        nom_jour_ferie as holiday_name

    from source

)

select * from renamed
