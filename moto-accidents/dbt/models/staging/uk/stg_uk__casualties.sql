with src as (
    select * from {{ source('bronze', 'uk_casualty') }}
)

select
    accident_index                                as accident_id,
    cast(accident_year as int)                    as accident_year,
    cast(vehicle_reference as int)                as vehicle_reference,
    cast(casualty_reference as int)               as casualty_reference,
    cast(casualty_class as int)                   as casualty_class_code, -- 1 driver/rider, 2 passenger, 3 pedestrian
    cast(casualty_severity as int)                as severity_code,
    cast(casualty_type as int)                    as casualty_type_code,  -- same code list as vehicle_type
    cast(nullif(sex_of_casualty, '-1') as int)    as sex_code,
    cast(nullif(age_of_casualty, '-1') as int)    as age
from src
