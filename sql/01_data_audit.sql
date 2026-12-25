/* checking whether primary keys are unique or not, are there any nulls in primary keys and total_rows should match with unique rows*/

SELECT 	'application_train' as table_name,
		count(*) as total_rows,
		count(distinct t.SK_ID_CURR) as unique_rows,
		/* calcualtng null values*/
		sum(case when t.SK_ID_CURR is null then 1 else 0 end) as null_rows,
		/* calcualting duplicate values(non null values - unique values)*/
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
		count(distinct b.SK_ID_BUREAU) as unique_rows,
		sum(case when b.sk_id_bureau is null then 1 else 0 end) as null_rows,
		(count(b.SK_ID_BUREAU) - count(distinct b.SK_ID_BUREAU)) as duplicate_rows
from main.bureau b
union all
select 'previous_application' as table_name,
		count(*) as total_rows,
		count(distinct b.sk_id_prev) as unique_rows,
		sum(case when b.sk_id_prev is null then 1 else 0 end) as null_rows,
		(count(b.SK_ID_prev) - count(distinct b.SK_ID_prev)) as duplicate_rows
from main.previous_application b
union all
select 'bureau_balance' as table_name,
		count(*) as total_rows,
		/* calcualting unique values for two primary key combinations*/
		(select count(*) 
		from (select distinct b.sk_id_bureau, b.months_balance 
				from main.bureau_balance b 
				where b.SK_ID_BUREAU is not null 
				and b.MONTHS_BALANCE is not null)d 
		) as unique_rows,
		sum(case when b.sk_id_bureau is null or b.months_balance is null then 1 else 0 end) as null_rows,
		/* calcualting duplicate rows for 2 primary combination keys*/
		(sum(case when b.sk_id_bureau is not null and b.months_balance is not null then 1 else 0 end)) - 
		(
			select count(*) 
			from (select distinct b.sk_id_bureau, b.months_balance 
					from main.bureau_balance b 
					where b.SK_ID_BUREAU is not null 
					and b.MONTHS_BALANCE is not null)d
		) as duplicate_rows
from main.bureau_balance b
union all
select  'pos_cash_balance' as table_name,
		count(*) as total_rows,
		(select count(*) from
		(
			select distinct pcb2.SK_ID_PREV , pcb2.MONTHS_BALANCE
			from main.POS_CASH_balance pcb2 
			where pcb2.SK_ID_PREV is not null 
			and pcb2.MONTHS_BALANCE is not null
		)d
		)as unique_rows,
		sum(case when pcb.sk_id_prev is null or pcb.months_balance is null then 1 else 0 end) as null_rows,
		(sum(case when pcb.sk_id_prev is not null or pcb.months_balance is not null then 1 else 0 end) - 
		(select count(*) from
		(
			select distinct pcb2.SK_ID_PREV , pcb2.MONTHS_BALANCE
			from main.POS_CASH_balance pcb2 
			where pcb2.SK_ID_PREV is not null 
			and pcb2.MONTHS_BALANCE is not null
		)d
		)) as unique_rows
from main.POS_CASH_balance pcb
union all
select  'credit_card_balance' as table_name,
		count(*) as total_rows,
		(select count(*) from
		(
			select distinct ccb2.SK_ID_PREV , ccb2.MONTHS_BALANCE
			from main.credit_card_balance ccb2 
			where ccb2.SK_ID_PREV is not null 
			and ccb2.MONTHS_BALANCE is not null
		)d
		)as unique_rows,
		sum(case when ccb.sk_id_prev is null or ccb.months_balance is null then 1 else 0 end) as null_rows,
		(sum(case when ccb.sk_id_prev is not null or ccb.months_balance is not null then 1 else 0 end) - 
		(select count(*) from
		(
			select distinct ccb2.SK_ID_PREV , ccb2.MONTHS_BALANCE
			from main.credit_card_balance ccb2 
			where ccb2.SK_ID_PREV is not null 
			and ccb2.MONTHS_BALANCE is not null
		)d
		)) as unique_rows
from main.credit_card_balance ccb
;

/* since installment_payments doesn't have any primary keys, just checking for null values in it*/
select count(*) as null_count
from main.installments_payments ip
where ip.SK_ID_CURR is null
or ip.SK_ID_PREV is null
;


/* sanity checking in training data mainly for target variable whether any nulls or unwanted values and default baseline rate*/
select count(*) as total_rows,
	   sum(case when t."TARGET" is null then 1 else 0 end) as null_targets,
	   sum(case when t."TARGET" not in (0, 1) then 1 else 0 end) as invalid_targets,
	   sum(t."TARGET") as total_defaulters,
	   round(avg(t."TARGET") * 100, 2) as baseline_default_rate
from main.application_train t
;


/* sanity checking in sample_submission data same for target variables*/
select count(*) as total_rows,
	   sum(case when ss."TARGET" is null then 1 else 0 end) as null_targets,
	   sum(case when ss."TARGET" < 0 or ss."TARGET" > 1 then 1 else 0 end) as invalid_targets
from main.sample_submission ss 
;


/* summarising all the columns in application table for overall view*/
create or replace temp table application_train_summary as
summarize
select * from main.application_train
;


/* getting null valued columns */
select column_name, null_percentage from application_train_summary
where null_percentage > 0
order by null_percentage desc
;

/* only looking at the columns which have null_percentage >20 to decide whether to remove them or not */
select column_name, null_percentage from application_train_summary
where null_percentage > 20
order by null_percentage desc
;


/* in the highly nulled columns except OCCUPATION_TYPE, EXT_SOURCE_1, OWN_CAR_AGE remaining all columns are giving the same amount of info only, now it leaves us with remaining 47 
 * house realted columns we can remove
 * But before removing them we will see whether having house_info and not having house_info anyhow effects the default rate with the help of one column APARTMENTS_AVG
 * Because all remaining columns are nearly the same type only
 */

select (case when t.APARTMENTS_AVG is not null then 1 else 0 end) as is_house_info,
		count(*) as total_rows,
		round(avg(t."TARGET") * 100, 2) as default_rate
from main.application_train t
group by 1
;

/* we can observe from above that there is a considerable amount of difference in default rate for both housing data provided rows and not provided rows, so we will not blindly 
 * delete them instead we will just use this is_house_info column as the new column and delete all remaining columns*/


select * from "temp".main.application_train_summary ats
;

select * from main.application_train t 
;

/* checking anamolities in categorical variables */
select ats.column_name, ats.approx_unique, ats.min , ats.max 
from "temp".main.application_train_summary ats
where ats.column_type = 'VARCHAR'
;

/* in CODE_GENDER,  ORGANIZATION_TYPE there are sentinal values, checking their percentage*/
select  round((sum(case when CODE_GENDER = 'XNA' then 1 else 0 end) / count(*)) * 100, 2) as unknown_gender_pct,
		round((sum(case when ORGANIZATION_TYPE = 'XNA' then 1 else 0 end) / count(*)) * 100, 2) as unknown_org_pct
from main.application_train
;

/* from above gender where xna are very very low, so we can safely remove those rows for better purposes*/

/* checking for numerical columns*/
/* checking anamolities in categorical variables */
select *
from "temp".main.application_train_summary ats
where ats.column_type <> 'VARCHAR'
;






