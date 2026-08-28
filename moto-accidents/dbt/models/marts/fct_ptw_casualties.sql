-- Grain: one killed/injured PTW rider or passenger (GB + FR).

with uk as (
    select
        'GB'                                   as country_code,
        cas.accident_id,
        col.accident_date,
        cas.accident_year,
        cast(cas.vehicle_reference as string)  as vehicle_reference,
        cast(cas.casualty_reference as string) as casualty_reference,
        case cas.casualty_class_code when 1 then 'rider' when 2 then 'passenger' end
                                               as person_role,
        sm.severity                            as severity,
        cas.age                                as age,
        case cas.sex_code when 1 then 'male' when 2 then 'female' end as sex
    from {{ ref('stg_uk__casualties') }} cas
    join {{ ref('stg_uk__collisions') }} col using (accident_id)
    join {{ ref('seed_uk_vehicle_type') }} vt
        on cas.casualty_type_code = vt.vehicle_type_code and vt.is_ptw
    left join {{ ref('seed_severity_map') }} sm
        on sm.country_code = 'GB'
        and sm.source_field = 'casualty_severity'
        and sm.source_code = cas.severity_code
    where cas.casualty_class_code in (1, 2) -- exclude pedestrians hit by a PTW
),

fr as (
    select
        'FR'                                   as country_code,
        u.accident_id,
        c.accident_date,
        c.accident_year,
        u.vehicle_reference,
        cast(null as string)                   as casualty_reference,
        case u.user_category_code when 1 then 'rider' when 2 then 'passenger' end
                                               as person_role,
        sm.severity                            as severity,
        c.accident_year - u.birth_year         as age,
        case u.sex_code when 1 then 'male' when 2 then 'female' end as sex
    from {{ ref('stg_fr__usagers') }} u
    join {{ ref('stg_fr__vehicules') }} v
        on u.accident_id = v.accident_id
        and u.vehicle_reference = v.vehicle_reference
    join {{ ref('stg_fr__caracteristiques') }} c
        on u.accident_id = c.accident_id
    left join {{ ref('seed_severity_map') }} sm
        on sm.country_code = 'FR'
        and sm.source_field = 'grav'
        and sm.source_code = u.severity_code
    where v.is_ptw
      and u.user_category_code in (1, 2)
      and u.severity_code in (2, 3, 4) -- killed / hospitalised / slight
)

select
    {{ surrogate_key([
        'country_code', 'accident_id', 'vehicle_reference', 'casualty_reference',
        'person_role', 'age', 'sex'
    ]) }} as ptw_casualty_key,
    *
from (select * from uk union all select * from fr)
