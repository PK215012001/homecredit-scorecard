SELECT 	'application_train' as table_name,
		count(*) as total_rows,
		count(distinct t.SK_ID_CURR) as unique_rows,
		sum(case when t.SK_ID_CURR is null then 1 else 0 end) as null_rows,
		(count(t.SK_ID_CURR) - count(distinct t.SK_ID_CURR)) as duplicate_rows
from main.application_train t
union all
SELECT 	'application_test' as table_name,
		count(*) as total_rows,
		count(distinct t.SK_ID_CURR) as unique_rows,
		sum(case when t.SK_ID_CURR is null then 1 else 0 end) as null_rows,
		(count(t.SK_ID_CURR) - count(distinct t.SK_ID_CURR)) as duplicate_rows
from main.application_test t
union all
SELECT 	'sample_submission' as table_name,
		count(*) as total_rows,
		count(distinct t.SK_ID_CURR) as unique_rows,
		sum(case when t.SK_ID_CURR is null then 1 else 0 end) as null_rows,
		(count(t.SK_ID_CURR) - count(distinct t.SK_ID_CURR)) as duplicate_rows
from main.sample_submission t
union all
select 'bureau' as table_name,
		count(*) as total_rows,
		count(b.SK_ID_BUREAU) as unique_rows,
		sum(case when b.sk_id_bureau is null then 1 else 0 end) as null_rows,
		(count(b.SK_ID_BUREAU) - count(b.SK_ID_BUREAU)) as duplicate_rows
from main.bureau b 
union all 
select 'previous_application' as table_name,
		count(*) as total_rows,
		count(b.sk_id_prev) as unique_rows,
		sum(case when b.sk_id_prev is null then 1 else 0 end) as null_rows,
		(count(b.SK_ID_prev) - count(b.SK_ID_prev)) as duplicate_rows
from main.previous_application b
;