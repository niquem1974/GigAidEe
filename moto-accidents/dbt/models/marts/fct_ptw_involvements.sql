-- Grain: one PTW vehicle involved in one accident (GB + FR; DE has no vehicle grain).

select
    {{ surrogate_key(['country_code', 'accident_id', 'vehicle_reference']) }}
        as ptw_involvement_key,
    {{ surrogate_key(['ptw_type', 'capacity_band', 'power_source']) }}
        as ptw_class_key,
    country_code,
    accident_id,
    accident_date,
    accident_year,
    vehicle_reference,
    engine_capacity_cc,
    vehicle_age_years,
    generic_make_model,
    style,
    rider_age,
    is_only_vehicle
from {{ ref('int_ptw_involvements') }}
