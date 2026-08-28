with src as (
    select * from {{ source('bronze', 'fr_caracteristiques') }}
)

select
    Num_Acc                                              as accident_id,
    -- an is 2-digit before 2019 vintages, 4-digit after
    case
        when length(an) = 4 then cast(an as int)
        else 2000 + cast(an as int)
    end                                                  as accident_year,
    make_date(
        case when length(an) = 4 then cast(an as int) else 2000 + cast(an as int) end,
        cast(mois as int),
        cast(jour as int)
    )                                                    as accident_date,
    -- hrmn is 'hmm'/'hhmm' before 2019, 'hh:mm' after
    replace(hrmn, ':', '')                               as accident_time_raw,
    cast(lum as int)                                     as light_conditions_code,
    dep                                                  as department_code,
    cast(agg as int)                                     as in_built_up_area_code,
    cast(atm as int)                                     as weather_code,
    cast(col as int)                                     as collision_type_code,
    try_cast(replace(lat, ',', '.') as double)           as latitude,
    try_cast(replace(long, ',', '.') as double)          as longitude
from src
