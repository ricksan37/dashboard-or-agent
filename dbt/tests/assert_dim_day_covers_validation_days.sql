-- Fails when dim_day and the validation files do not cover exactly the same
-- days: a day of the validations missing from the dimension would lose its
-- week and its category on the dashboard, a day of the dimension without
-- validations would show as an empty day.

with validation_days as (

    select distinct day
    from {{ ref('stg_validations__daily') }}

)

select
    coalesce(validation_days.day, dim_day.day) as day,
    validation_days.day is null as missing_from_validations,
    dim_day.day is null as missing_from_dim_day

from validation_days
full outer join {{ ref('dim_day') }} as dim_day
    on validation_days.day = dim_day.day
where validation_days.day is null
    or dim_day.day is null
