with src as (
    select * from {{ source('bronze', 'uk_vehicle') }}
),

typed as (
    select
        accident_index                                   as accident_id,
        cast(accident_year as int)                       as accident_year,
        cast(vehicle_reference as int)                   as vehicle_reference,
        cast(vehicle_type as int)                        as vehicle_type_code,
        cast(nullif(engine_capacity_cc, '-1') as int)    as engine_capacity_cc,
        cast(nullif(propulsion_code, '-1') as int)       as propulsion_code,
        cast(nullif(age_of_vehicle, '-1') as int)        as vehicle_age_years,
        upper(nullif(generic_make_model, '-1'))          as generic_make_model,
        cast(nullif(sex_of_driver, '-1') as int)         as sex_of_driver_code,
        cast(nullif(age_of_driver, '-1') as int)         as age_of_driver
    from src
)

select
    t.*,
    vt.is_ptw,
    vt.ptw_type,
    -- exact cc refines the band implied by the type code where available
    case
        when vt.is_ptw and t.engine_capacity_cc is not null then
            case
                when t.engine_capacity_cc <= 50 then 'le_50'
                when t.engine_capacity_cc <= 125 then '51_125'
                when t.engine_capacity_cc <= 500 then '126_500'
                else 'gt_500'
            end
        else vt.capacity_band
    end as capacity_band,
    case
        when t.propulsion_code = 1 then 'ice'      -- petrol
        when t.propulsion_code = 2 then 'ice'      -- heavy oil
        when t.propulsion_code = 3 then 'electric'
        when t.propulsion_code = 8 then 'hybrid'   -- hybrid electric
        when t.propulsion_code is null then vt.power_source
        else 'other'
    end as power_source
from typed t
left join {{ ref('seed_uk_vehicle_type') }} vt
    on t.vehicle_type_code = vt.vehicle_type_code
