with src as (
    select * from {{ source('bronze', 'uk_collision') }}
)

select
    accident_index                                        as accident_id,
    cast(accident_year as int)                            as accident_year,
    to_date(`date`, 'dd/MM/yyyy')                         as accident_date,
    try_cast(`time` as string)                            as accident_time,
    cast(accident_severity as int)                        as severity_code,
    cast(number_of_vehicles as int)                       as number_of_vehicles,
    cast(number_of_casualties as int)                     as number_of_casualties,
    try_cast(longitude as double)                         as longitude,
    try_cast(latitude as double)                          as latitude,
    cast(nullif(speed_limit, '-1') as int)                as speed_limit_mph,
    cast(nullif(road_type, '-1') as int)                  as road_type_code,
    cast(nullif(light_conditions, '-1') as int)           as light_conditions_code,
    cast(nullif(weather_conditions, '-1') as int)         as weather_conditions_code,
    cast(nullif(road_surface_conditions, '-1') as int)    as road_surface_code,
    cast(nullif(urban_or_rural_area, '-1') as int)        as urban_rural_code
from src
