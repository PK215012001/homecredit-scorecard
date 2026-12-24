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
	   sum(case when ss."TARGET" < 0 or ss."TARGET" > 1 then 1 else 0 end) asinvalid_targets
from main.sample_submission ss 
;