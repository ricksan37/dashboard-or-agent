-- Fact table of the daily validations.
-- Grain: 1 row = 1 day x zone x ticket type. The profile is a property of the
-- ticket type (seed_ticket_profile) and the department one of the zone: both
-- are kept because every chart colours or filters by them. Stop codes are
-- summed away, and so are the complementary rows of a same key (the 644
-- repeated keys of PTE DE CLICHY).
-- The rows without zone (the "Inconnu" station) are kept, with a NULL zone and
-- department, so the total is the one of the files (2,231,384,058): the map and
-- the rankings leave them out by filtering on the zone.

select
    day,
    zone_id,
    ticket_type,
    profile,
    department,
    sum(validation_count) as validation_count

from {{ ref('int_validations_resolved') }}
group by day, zone_id, ticket_type, profile, department
