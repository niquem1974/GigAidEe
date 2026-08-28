-- Helper: most frequent PTW make/models not yet matched by seed_make_model_style.
-- Use this list to grow the seed; not part of the marts DAG.

with ptw as (
    select generic_make_model
    from {{ ref('stg_uk__vehicles') }}
    where is_ptw and generic_make_model is not null
),

matched as (
    select p.generic_make_model
    from ptw p
    join {{ ref('seed_make_model_style') }} s
        on p.generic_make_model like s.make_model_pattern
)

select
    generic_make_model,
    count(*) as n_involvements
from ptw
where generic_make_model not in (select generic_make_model from matched)
group by 1
order by n_involvements desc
