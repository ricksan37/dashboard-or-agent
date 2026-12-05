-- Fails when the aggregation changes the total of the validations: it must be
-- identical before and after every operation (2,231,384,058 on the four
-- quarters).

with before_aggregation as (

    select sum(validation_count) as validation_total
    from {{ ref('int_validations_resolved') }}

),

after_aggregation as (

    select sum(validation_count) as validation_total
    from {{ ref('fct_validation_daily') }}

)

select
    before_aggregation.validation_total as total_before,
    after_aggregation.validation_total as total_after

from before_aggregation
cross join after_aggregation
where before_aggregation.validation_total is distinct from after_aggregation.validation_total
