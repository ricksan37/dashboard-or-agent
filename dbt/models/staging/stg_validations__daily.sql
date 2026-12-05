-- Staging model for the daily rail-network validations (Île-de-France Mobilités).
-- Grain: 1 row = 1 row of the quarterly CSV files (day, stop, network, ticket type).
-- No business logic here: explicit typing and normalisation, nothing else.
--
-- The source is read as text because the column types differ from one quarter
-- to the next: the 2nd quarter file writes "100.0" and "123.0" for the operator
-- code and the validation count, and the zone id carries a ".0" in three of the
-- four files. Every choice below was measured on the source files.
--
-- Choices:
--   - integers go through double first, which absorbs the ".0" (no value has a
--     real decimal part);
--   - the three STIF codes stay text: the stop code has leading zeros (for
--     example 00490909) and "ND" values, and the stop identity is the
--     combination of the three codes;
--   - a negative zone id (-1, written "-1.0" in the 4th quarter) is the same
--     "unknown zone" as the empty ids of the other quarters: NULL here, the
--     known ones are corrected later by a seed;
--   - "Contrat Solidarite Transport" (no accent, 4th quarter) is the same ticket
--     type as "Contrat Solidarité Transport" (the other three quarters).

with source as (

    select * from {{ source('validations', 'daily') }}

),

renamed as (

    select
        cast(jour as date) as day,
        regexp_replace(code_stif_trns, '\.0$', '') as operator_code,
        code_stif_res as network_code,
        code_stif_arret as stop_code,
        case
            when cast(id_zdc as double) < 0 then null
            else cast(cast(id_zdc as double) as bigint)
        end as zone_id,
        libelle_arret as stop_label,
        case categorie_titre
            when 'Contrat Solidarite Transport' then 'Contrat Solidarité Transport'
            else categorie_titre
        end as ticket_type,
        cast(cast(nb_vald as double) as bigint) as validation_count,
        regexp_extract(filename, 'par-jour-(.+)\.csv', 1) as source_file

    from source

)

select * from renamed
