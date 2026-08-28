{# Deterministic surrogate key from a list of columns (null-safe).
   Local equivalent of dbt_utils.generate_surrogate_key, kept in-repo so the
   project has no package dependencies. #}
{% macro surrogate_key(fields) -%}
md5(concat_ws('||',
    {%- for f in fields %}
    coalesce(cast({{ f }} as string), '_null_'){{ "," if not loop.last }}
    {%- endfor %}
))
{%- endmacro %}
