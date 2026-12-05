-- Dimension of the interchange zones used by the dashboard.
-- Grain: 1 row = 1 zone. Perimeter: metro, rail and tram zones of the 8
-- Île-de-France departments (957 zones, measured on the referential of
-- 2026-11-22), whether or not they received validations. The rule is
-- business-based, not data-based, so a new quarter does not change it.
--
-- Choices:
--   - the mode follows the referential (ZdCType, "the strongest mode") for
--     metro and tram; a rail zone is refined by the rail lines serving it:
--     RER and Transilien, RER only, Transilien only, or other rail (TER,
--     shuttles, tram-trains and zones without a rail line). The tooltip column
--     lists every non-bus line, whatever the mode;
--   - Lambert 93 coordinates are converted to longitude and latitude with the
--     DuckDB spatial extension (always_xy: x is the longitude), rounded to
--     6 decimals (about 10 cm).
--   - station_label is the label of the station selector of the dashboard: the
--     zone name and its commune, unique over the zones.

with zones as (

    select * from {{ ref('stg_zones__interchange') }}

),

perimeter as (

    select *
    from zones
    where zone_type in ('metroStation', 'railStation', 'onstreetTram')
        and department in ('75', '77', '78', '91', '92', '93', '94', '95')

),

line_names as (

    -- Several lines can share a short name (two TER lines, for example): the
    -- tooltip lists each name once per mode.
    select distinct zone_id, transport_mode, line_short_name
    from {{ ref('int_zone_lines') }}

),

zone_lines as (

    select
        zone_id,
        bool_or(transport_mode = 'RapidTransit') as serves_rer,
        bool_or(transport_mode = 'LocalTrain') as serves_transilien,
        string_agg(
            line_short_name,
            ', '
            order by
                case transport_mode
                    when 'Metro' then 1
                    when 'RapidTransit' then 2
                    when 'LocalTrain' then 3
                    when 'regionalRail' then 4
                    when 'Tramway' then 5
                    when 'RailShuttle' then 6
                    when 'CableWay' then 7
                    else 8
                end,
                try_cast(line_short_name as integer),
                line_short_name
        ) as lines_served

    from line_names
    group by zone_id

),

converted as (

    select
        perimeter.*,
        zone_lines.serves_rer,
        zone_lines.serves_transilien,
        zone_lines.lines_served,
        st_transform(
            st_point(perimeter.x_lambert93, perimeter.y_lambert93), 'EPSG:2154', 'EPSG:4326', always_xy := true
        ) as point_wgs84

    from perimeter
    left join zone_lines
        on perimeter.zone_id = zone_lines.zone_id

)

select
    zone_id,
    zone_name,
    town,
    zone_name || ' (' || town || ')' as station_label,
    department,
    case
        when zone_type = 'metroStation' then 'Métro'
        when zone_type = 'onstreetTram' then 'Tramway'
        when coalesce(serves_rer, false) and coalesce(serves_transilien, false) then 'RER et Transilien'
        when coalesce(serves_rer, false) then 'RER'
        when coalesce(serves_transilien, false) then 'Transilien'
        else 'Autre ferroviaire'
    end as mode,
    lines_served,
    round(st_x(point_wgs84), 6) as longitude,
    round(st_y(point_wgs84), 6) as latitude

from converted
