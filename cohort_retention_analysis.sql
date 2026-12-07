with step1_clean_and_replace as (
    select
	user_id,
	promo_signup_flag,
	   signup_datetime as original_datetime,
	   replace(
           replace(
               split_part(trim(signup_datetime), ' ', 1),
               '.', '-'
           ),
           '/', '-'
       ) as standard_date_string
from cohort_users_raw
where signup_datetime is not null 
),
cleaned_cohort_users as(
select user_id, 
promo_signup_flag,
original_datetime, 
case 
	when length(split_part(standard_date_string, '-', 3)) = 4
	    then to_date(standard_date_string, 'DD-MM-YYYY')
	when length(split_part(standard_date_string, '-', 3)) = 2
	    then to_date(standard_date_string, 'DD-MM-YY')
	end as signup_date_clean
	from step1_clean_and_replace
),
step1_clean_events as(
select event_id, 
user_id, 
event_datetime as original_event_datetime,
event_type,
replace(
replace(
split_part(trim(event_datetime), ' ', 1),
'.', '-'),
'/', '-') as standard_date_string
from cohort_events_raw 
where event_datetime is not null
and event_type not ilike '%test%'
),
cleaned_cohort_events as (
select
	event_id,
	user_id,
	event_type,
	original_event_datetime,
	case
		when length(split_part(standard_date_string, '-', 3)) = 4
	then to_date(standard_date_string, 'DD-MM-YYYY')
		when length(split_part(standard_date_string, '-', 3)) = 2
	then to_date(standard_date_string, 'DD-MM-YY')
	end as event_date_clean
from step1_clean_events 
),
joined_data as(
SELECT
u.promo_signup_flag,
u.user_id,
to_char(u.signup_date_clean, 'YYYY-MM') as cohort_month,
to_char(e.event_date_clean, 'YYYY-MM') as event_month,
(extract(year from e.event_date_clean) - extract(year from u.signup_date_clean)) * 12 +
(extract(month from e.event_date_clean) - extract(month from u.signup_date_clean)) as month_offset
from cleaned_cohort_users u
join cleaned_cohort_events e on u.user_id = e.user_id
where u.signup_date_clean is not null 
  and e.event_date_clean is not null 
)
select promo_signup_flag,
cohort_month, 
month_offset, 
count(distinct user_id) as users_total
from joined_data 
where event_month between '2025-01' and '2025-06'
group by promo_signup_flag, cohort_month, month_offset
order by promo_signup_flag, cohort_month, month_offset;
