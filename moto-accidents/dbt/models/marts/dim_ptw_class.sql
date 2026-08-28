-- Conformed PTW classification dimension.

with combos as (
    select distinct ptw_type, capacity_band, power_source
    from {{ ref('int_ptw_involvements') }}
    where ptw_type is not null
)

select
    {{ surrogate_key(['ptw_type', 'capacity_band', 'power_source']) }}
        as ptw_class_key,
    ptw_type,
    coalesce(capacity_band, 'unknown') as capacity_band,
    coalesce(power_source, 'unknown') as power_source
from combos
