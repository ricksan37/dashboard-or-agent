-- Fails when the conversion of the spatial extension drifts from the pyproj
-- reference on five zones (tolerance 0.000001 degree, about 10 cm). The
-- reference values come from pyproj (EPSG:2154 to EPSG:4326, always_xy),
-- computed on 2026-11-29 from the zones file.

with reference as (

    select * from (values
        (60448, 2.408405, 48.6263),
        (63278, 2.368248, 48.729014),
        (71379, 2.282667, 48.878064),
        (71434, 2.360445, 48.884414),
        (72225, 2.314238, 48.920059)
    ) as t(zone_id, longitude, latitude)

)

select
    reference.zone_id,
    dim_zone.longitude as actual_longitude,
    reference.longitude as expected_longitude,
    dim_zone.latitude as actual_latitude,
    reference.latitude as expected_latitude

from reference
left join {{ ref('dim_zone') }} as dim_zone
    on reference.zone_id = dim_zone.zone_id
where dim_zone.zone_id is null
    or abs(dim_zone.longitude - reference.longitude) > 0.000001
    or abs(dim_zone.latitude - reference.latitude) > 0.000001
