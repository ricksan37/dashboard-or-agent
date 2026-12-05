-- Staging model for the school holiday periods (Éducation nationale, "Le
-- calendrier scolaire").
-- Grain: 1 row = 1 row of the file: a period, a population and an academy.
-- 225 rows: Zone C only, with Créteil, Paris and Versailles on identical
-- dates, so every period appears three times; the deduplication is downstream.
-- Typing and renaming only.
--
-- Choices:
--   - the dates are written with a timezone suffix ("2025-10-18T00:00:00+02:00")
--     and are local calendar dates: only the first ten characters are kept, so
--     no timezone conversion can shift a day;
--   - end_date is the day classes resume: a period covers the days
--     from start_date included to end_date excluded (checked on the weekdays of
--     the periods of the study).

with source as (

    select * from {{ source('school_calendar', 'periods') }}

),

renamed as (

    select
        description as period_name,
        population,
        cast(left("Date de début", 10) as date) as start_date,
        cast(left("Date de fin", 10) as date) as end_date,
        "Académies" as academy,
        zones as school_zone,
        annee_scolaire as school_year

    from source

)

select * from renamed
