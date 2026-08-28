-- One row per PTW vehicle involved in an accident, harmonised across countries.
-- Germany is excluded here (no per-vehicle records) — see fct_ptw_accidents.

with uk as (
    select
        'GB'                          as country_code,
        v.accident_id,
        c.accident_date,
        v.accident_year,
        cast(v.vehicle_reference as string) as vehicle_reference,
        v.ptw_type,
        v.capacity_band,
        v.power_source,
        v.engine_capacity_cc,
        v.vehicle_age_years,
        v.generic_make_model,
        s.style,
        v.age_of_driver               as rider_age,
        c.severity_code               as accident_severity_code,
        c.number_of_vehicles = 1      as is_only_vehicle
    from {{ ref('stg_uk__vehicles') }} v
    join {{ ref('stg_uk__collisions') }} c using (accident_id)
    left join {{ ref('seed_make_model_style') }} s
        on v.generic_make_model like s.make_model_pattern
    where v.is_ptw
    qualify row_number() over (
        partition by v.accident_id, v.vehicle_reference order by s.style
    ) = 1  -- first matching style pattern wins
),

fr_vehicle_counts as (
    select accident_id, count(*) as n_vehicles
    from {{ ref('stg_fr__vehicules') }}
    group by 1
),

fr_rider as (
    -- driver's birth year per vehicle, for rider age
    select accident_id, vehicle_reference, min(birth_year) as birth_year
    from {{ ref('stg_fr__usagers') }}
    where user_category_code = 1
    group by 1, 2
),

fr as (
    select
        'FR'                          as country_code,
        v.accident_id,
        c.accident_date,
        c.accident_year,
        v.vehicle_reference,
        v.ptw_type,
        v.capacity_band,
        v.power_source,
        cast(null as int)             as engine_capacity_cc,
        cast(null as int)             as vehicle_age_years,
        cast(null as string)          as generic_make_model,
        cast(null as string)          as style,
        c.accident_year - r.birth_year as rider_age,
        cast(null as int)             as accident_severity_code, -- accident-level severity derived in facts
        vc.n_vehicles = 1             as is_only_vehicle
    from {{ ref('stg_fr__vehicules') }} v
    join {{ ref('stg_fr__caracteristiques') }} c using (accident_id)
    left join fr_vehicle_counts vc using (accident_id)
    left join fr_rider r
        on v.accident_id = r.accident_id
        and v.vehicle_reference = r.vehicle_reference
    where v.is_ptw
)

select * from uk
union all
select * from fr
