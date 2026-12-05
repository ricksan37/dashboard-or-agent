-- Singular test: ticket_type is one of the seven titles seen in the four files,
-- once the staging model has fixed the accent of "Contrat Solidarité Transport".
--
-- NOT IN returns no row for a NULL (NULL not in (...) is unknown, not true):
-- the NULL case is covered by the not_null test on the column.
-- dbt contract: 0 rows = pass, >= 1 row = fail.

select
    ticket_type,
    count(*) as n_rows
from {{ ref('stg_validations__daily') }}
where ticket_type not in (
    'Amethyste',
    'Autres titres',
    'Contrat Solidarité Transport',
    'Forfait Navigo',
    'Forfaits courts',
    'Imagine R',
    'NON DEFINI'
)
group by ticket_type
