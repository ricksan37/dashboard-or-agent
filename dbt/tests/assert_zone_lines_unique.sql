-- Fails when a (zone, line) pair appears twice: the union removes identical
-- rows, but a line with two different short names or modes would survive it
-- and double the line in the tooltip.

select
    zone_id,
    line_id,
    count(*) as row_count

from {{ ref('int_zone_lines') }}
group by zone_id, line_id
having count(*) > 1
