with src as (
    select * from {{ source('bronze', 'fr_usagers') }}
)

select
    Num_Acc                       as accident_id,
    id_vehicule                   as vehicle_id,       -- null before 2019
    num_veh                       as vehicle_reference,
    cast(place as int)            as seat_position_code,
    cast(catu as int)             as user_category_code, -- 1 driver, 2 passenger, 3 pedestrian
    cast(grav as int)             as severity_code,      -- 1 unharmed 2 killed 3 hospitalised 4 slight
    cast(sexe as int)             as sex_code,
    try_cast(an_nais as int)      as birth_year,
    cast(_source_year as int)     as source_year
from src
