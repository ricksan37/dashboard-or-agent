-- Fails when the resolution changes the number of rows or the total of
-- validations: the totals must be identical before and after every operation.

with before_resolution as (

    select count(*) as row_count, sum(validation_count) as validation_total
    from {{ ref('stg_validations__daily') }}

),

after_resolution as (

    select count(*) as row_count, sum(validation_count) as validation_total
    from {{ ref('int_validations_resolved') }}

)

select
    before_resolution.row_count as rows_before,
    after_resolution.row_count as rows_after,
    before_resolution.validation_total as total_before,
    after_resolution.validation_total as total_after

from before_resolution
cross join after_resolution
where before_resolution.row_count is distinct from after_resolution.row_count
    or before_resolution.validation_total is distinct from after_resolution.validation_total
