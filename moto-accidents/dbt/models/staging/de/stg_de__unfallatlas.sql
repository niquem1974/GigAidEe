with src as (
    select * from {{ source('bronze', 'de_unfallatlas') }}
)

select
    -- no stable natural key across vintages; build one
    concat_ws('-', UJAHR, ULAND, coalesce(UIDENTSTLAE, OBJECTID)) as accident_id,
    cast(UJAHR as int)                                   as accident_year,
    cast(UMONAT as int)                                  as accident_month,
    cast(USTUNDE as int)                                 as accident_hour,
    cast(UWOCHENTAG as int)                              as day_of_week_code, -- 1 = Sunday
    cast(UKATEGORIE as int)                              as severity_code,    -- worst outcome in accident
    cast(UART as int)                                    as accident_kind_code,
    cast(UTYP1 as int)                                   as accident_type_code,
    cast(ULICHTVERH as int)                              as light_conditions_code,
    cast(IstKrad as int) = 1                             as is_ptw_involved,  -- Kraftrad incl. mopeds
    cast(IstRad as int) = 1                              as is_bicycle_involved,
    cast(IstPKW as int) = 1                              as is_car_involved,
    cast(IstFuss as int) = 1                             as is_pedestrian_involved,
    ULAND                                                as state_code,
    try_cast(replace(XGCSWGS84, ',', '.') as double)     as longitude,
    try_cast(replace(YGCSWGS84, ',', '.') as double)     as latitude
from src
