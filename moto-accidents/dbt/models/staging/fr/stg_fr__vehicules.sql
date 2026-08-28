with src as (
    select * from {{ source('bronze', 'fr_vehicules') }}
),

typed as (
    select
        Num_Acc                          as accident_id,
        id_vehicule                      as vehicle_id,      -- null before 2019
        num_veh                          as vehicle_reference,
        lpad(cast(catv as string), 2, '0') as catv_code,
        try_cast(motor as int)           as motor_code,      -- null before 2019
        cast(_source_year as int)        as source_year
    from src
)

select
    t.*,
    c.is_ptw,
    c.ptw_type,
    c.capacity_band,
    case t.motor_code
        when 1 then 'ice'
        when 2 then 'hybrid'
        when 3 then 'electric'
        when 4 then 'other'   -- hydrogen
        else 'unknown'
    end as power_source
from typed t
left join {{ ref('seed_fr_catv') }} c
    on t.catv_code = c.catv_code
