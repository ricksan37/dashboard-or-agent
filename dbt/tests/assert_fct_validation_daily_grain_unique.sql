-- Fails when a (day, zone, ticket type) appears twice in the fact table. A NULL
-- zone counts as one value here: the "Inconnu" station has one row per day and
-- ticket type.

select
    day,
    zone_id,
    ticket_type,
    count(*) as row_count

from {{ ref('fct_validation_daily') }}
group by day, zone_id, ticket_type
having count(*) > 1
