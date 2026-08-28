-- Grain: one accident involving at least one PTW — all countries, including
-- Germany (which only supports this grain). accident_severity is the worst
-- outcome in the accident, harmonised.

with uk as (
    select
        'GB'                       as country_code,
        c.accident_id,
        c.accident_date,
        c.accident_year,
        sm.severity                as accident_severity,
        c.number_of_vehicles,
        c.longitude,
        c.latitude
    from {{ ref('stg_uk__collisions') }} c
    left join {{ ref('seed_severity_map') }} sm
        on sm.country_code = 'GB'
        and sm.source_field = 'accident_severity'
        and sm.source_code = c.severity_code
    where exists (
        select 1 from {{ ref('stg_uk__vehicles') }} v
        where v.accident_id = c.accident_id and v.is_ptw
    )
),

fr_severity as (
    -- derive accident-level worst outcome from users
    select
        accident_id,
        min(case severity_code when 2 then 1 when 3 then 2 when 4 then 3 else 4 end)
            as severity_rank
    from {{ ref('stg_fr__usagers') }}
    group by 1
),

fr as (
    select
        'FR'                       as country_code,
        c.accident_id,
        c.accident_date,
        c.accident_year,
        case s.severity_rank
            when 1 then 'killed' when 2 then 'serious' when 3 then 'slight'
            else 'unharmed'
        end                        as accident_severity,
        vc.n_vehicles              as number_of_vehicles,
        c.longitude,
        c.latitude
    from {{ ref('stg_fr__caracteristiques') }} c
    left join fr_severity s using (accident_id)
    left join (
        select accident_id, count(*) as n_vehicles
        from {{ ref('stg_fr__vehicules') }} group by 1
    ) vc using (accident_id)
    where exists (
        select 1 from {{ ref('stg_fr__vehicules') }} v
        where v.accident_id = c.accident_id and v.is_ptw
    )
),

de as (
    select
        'DE'                       as country_code,
        u.accident_id,
        -- day is not published; use first of month for a joinable date
        make_date(u.accident_year, u.accident_month, 1) as accident_date,
        u.accident_year,
        sm.severity                as accident_severity,
        cast(null as bigint)       as number_of_vehicles,
        u.longitude,
        u.latitude
    from {{ ref('stg_de__unfallatlas') }} u
    left join {{ ref('seed_severity_map') }} sm
        on sm.country_code = 'DE'
        and sm.source_field = 'ukategorie'
        and sm.source_code = u.severity_code
    where u.is_ptw_involved
)

select
    {{ surrogate_key(['country_code', 'accident_id']) }}
        as ptw_accident_key,
    *
from (
    select * from uk
    union all select * from fr
    union all select * from de
)
