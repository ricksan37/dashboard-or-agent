-- Intermediate model: validations with the zone identifier corrected, the
-- traveller profile and the department added.
-- Grain unchanged from stg_validations__daily: 1 row = 1 row of the quarterly
-- files. Every join is a left join and every join key is unique on its right
-- side (tested), so no row is dropped or duplicated.
--
-- Choices:
--   - the corrections are keyed on (zone_id, stop_label), never on the id
--     alone: 74000 is shared by LA CHAPELLE and MAGENTA;
--   - "is not distinct from" lets the NULL id of Aéroport d'Orly match its
--     correction (a plain "=" never matches NULL);
--   - a station without zone ("Inconnu") keeps a NULL zone_id and department:
--     it stays in the totals and only leaves the map.

with validations as (

    select * from {{ ref('stg_validations__daily') }}

),

id_corrections as (

    select * from {{ ref('seed_id_corrections') }}

),

ticket_profiles as (

    select * from {{ ref('seed_ticket_profile') }}

),

zones as (

    select zone_id, department from {{ ref('stg_zones__interchange') }}

),

corrected as (

    select
        validations.day,
        validations.operator_code,
        validations.network_code,
        validations.stop_code,
        coalesce(id_corrections.corrected_zone_id, validations.zone_id) as zone_id,
        validations.stop_label,
        validations.ticket_type,
        ticket_profiles.profile,
        validations.validation_count,
        validations.source_file

    from validations
    left join id_corrections
        on validations.zone_id is not distinct from id_corrections.zone_id
        and validations.stop_label = id_corrections.stop_label
    left join ticket_profiles
        on validations.ticket_type = ticket_profiles.ticket_type

),

resolved as (

    select
        corrected.day,
        corrected.operator_code,
        corrected.network_code,
        corrected.stop_code,
        corrected.zone_id,
        corrected.stop_label,
        corrected.ticket_type,
        corrected.profile,
        zones.department,
        corrected.validation_count,
        corrected.source_file

    from corrected
    left join zones
        on corrected.zone_id = zones.zone_id

)

select * from resolved
