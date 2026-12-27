--checking whether primary keys are unique or not, are there any nulls in primary keys and total_rows should match with unique rows

SELECT 	'application_train' as table_name,
		count(*) as total_rows,
		count(distinct t.SK_ID_CURR) as unique_rows,
		--calcualtng null values
		sum(case when t.SK_ID_CURR is null then 1 else 0 end) as null_rows,
		--calcualting duplicate values(non null values - unique values)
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
		--calcualting unique values for two column primary key
		(select count(*) 
		from (select distinct b.sk_id_bureau, b.months_balance 
				from main.bureau_balance b 
				where b.SK_ID_BUREAU is not null 
				and b.MONTHS_BALANCE is not null)d 
		) as unique_rows,
		sum(case when b.sk_id_bureau is null or b.months_balance is null then 1 else 0 end) as null_rows,
		--calcualting duplicate rows for 2 primary combination keys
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

--since installment_payments doesn't have any primary keys, just checking for null values in it
select count(*) as null_count
from main.installments_payments ip
where ip.SK_ID_CURR is null
or ip.SK_ID_PREV is null
;

--sanity checking in training data mainly for target variable whether any nulls or unwanted values and default baseline rate
select count(*) as total_rows,
	   sum(case when t."TARGET" is null then 1 else 0 end) as null_targets,
	   sum(case when t."TARGET" not in (0, 1) then 1 else 0 end) as invalid_targets,
	   sum(t."TARGET") as total_defaulters,
	   round(avg(t."TARGET") * 100, 2) as baseline_default_rate
from main.application_train t
;

--sanity checking in sample_submission data same for target variables
select count(*) as total_rows,
	   sum(case when ss."TARGET" is null then 1 else 0 end) as null_targets,
	   sum(case when ss."TARGET" < 0 or ss."TARGET" > 1 then 1 else 0 end) as invalid_targets
from main.sample_submission ss 
;


----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------


--summarising all the columns in application table for overall view
create or replace temp table application_train_summary as
summarize
select * from main.application_train
;

--getting null valued columns
select column_name, null_percentage from application_train_summary
where null_percentage > 0
order by null_percentage desc
;

--only looking at the columns which have null_percentage >20 to decide whether to remove them or not 
select column_name, null_percentage from application_train_summary
where null_percentage > 20
order by null_percentage desc
;

-- in the highly nulled columns except OCCUPATION_TYPE, EXT_SOURCE_1, OWN_CAR_AGE remaining all columns are giving the same amount of info only, now it leaves us with remaining 47 
-- house realted columns we can remove
-- But before removing them we will see whether having house_info and not having house_info anyhow effects the default rate with the help of one column APARTMENTS_AVG
-- Because all remaining columns are nearly the same type only

select (case when t.APARTMENTS_AVG is not null then 1 else 0 end) as is_house_info,
		count(*) as total_rows,
		round(avg(t."TARGET") * 100, 2) as default_rate
from main.application_train t
group by 1
;

-- we can observe from above that there is a considerable amount of difference in default rate for both housing data provided rows and not provided rows, so we will not blindly 
-- delete them instead we will just use this is_house_info column as the new column and delete all remaining columns*/

--checking anamolities in categorical variables
select ats.column_name, ats.approx_unique, ats.min , ats.max 
from "temp".main.application_train_summary ats
where ats.column_type = 'VARCHAR'
;


-- checking all sub categories inside categories
select 'NAME_CONTRACT_TYPE' as category,
		t.NAME_CONTRACT_TYPE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.NAME_CONTRACT_TYPE
union all
select 'CODE_GENDER' as category,
		t.CODE_GENDER as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.CODE_GENDER
union all
select 'FLAG_OWN_CAR' as category,
		t.FLAG_OWN_CAR as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.FLAG_OWN_CAR
union all
select 'FLAG_OWN_REALTY' as category,
		t.FLAG_OWN_REALTY as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.FLAG_OWN_REALTY
union all
select 'NAME_TYPE_SUITE' as category,
		t.NAME_TYPE_SUITE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.NAME_TYPE_SUITE
union all
select 'NAME_INCOME_TYPE' as category,
		t.NAME_INCOME_TYPE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.NAME_INCOME_TYPE
union all
select 'NAME_EDUCATION_TYPE' as category,
		t.NAME_EDUCATION_TYPE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.NAME_EDUCATION_TYPE
union all
select 'NAME_FAMILY_STATUS' as category,
		t.NAME_FAMILY_STATUS as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.NAME_FAMILY_STATUS
union all
select 'NAME_HOUSING_TYPE' as category,
		t.NAME_HOUSING_TYPE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.NAME_HOUSING_TYPE
union all
select 'OCCUPATION_TYPE' as category,
		t.OCCUPATION_TYPE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.OCCUPATION_TYPE
union all
select 'WEEKDAY_APPR_PROCESS_START' as category,
		t.WEEKDAY_APPR_PROCESS_START as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.WEEKDAY_APPR_PROCESS_START
union all
select 'ORGANIZATION_TYPE' as category,
		t.ORGANIZATION_TYPE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.ORGANIZATION_TYPE
union all
select 'FONDKAPREMONT_MODE' as category,
		t.FONDKAPREMONT_MODE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.FONDKAPREMONT_MODE
union all
select 'HOUSETYPE_MODE' as category,
		t.HOUSETYPE_MODE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.HOUSETYPE_MODE
union all
select 'WALLSMATERIAL_MODE' as category,
		t.WALLSMATERIAL_MODE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.application_train t 
group by t.WALLSMATERIAL_MODE
order by category, pct desc
;

-- shortcut for above
select category,
	   sub_category,
	   count(*) as total_rows,
	   round(100 * count(*) / sum(count(*)) over(partition by category), 2) as pct
from main.application_train
unpivot include nulls(
	sub_category
	FOR category in (
		NAME_CONTRACT_TYPE,
		CODE_GENDER,
		FLAG_OWN_CAR,
		FLAG_OWN_REALTY,
		NAME_TYPE_SUITE,
		NAME_INCOME_TYPE,
		NAME_EDUCATION_TYPE,
		NAME_FAMILY_STATUS,
		NAME_HOUSING_TYPE,
		OCCUPATION_TYPE,
		WEEKDAY_APPR_PROCESS_START,
		ORGANIZATION_TYPE,
		FONDKAPREMONT_MODE,
		HOUSETYPE_MODE,
		WALLSMATERIAL_MODE
	)
)
group by category, sub_category
order by category, total_rows desc
;

-- in CODE_GENDER,  ORGANIZATION_TYPE there are sentinal values
-- from above gender where xna are very very low, so we can safely remove those rows for better purposes

-- checking for numerical columns
select ats.column_name, ats.min , ats.q25, ats.q50, ats.q75, ats.max, ats.approx_unique, ats.null_percentage 
from "temp".main.application_train_summary ats
where ats.column_type <> 'VARCHAR'
;

-- DAYS_EMPLOYED has sentinal values
select round(avg(case when t.DAYS_EMPLOYED = 365243 then 1 else 0 end) * 100, 2) as sentinal_pct
from main.application_train t 
;

-- days_employed has nearly 18% sentinal values, we will see the baseline_default rate
select (case when t.DAYS_EMPLOYED = 365243 then 'sentinal' else 'normal' end) as emplyment_flag,
		count(*) as total_loans,
		round(avg(t."TARGET") * 100, 2) as default_rate
from main.application_train t
group by 1
;
-- both grps have considerable default rate so can't able to delete all sentianl rows

-- outliers checking
select * from "temp".main.application_train_summary where column_type <> 'VARCHAR'
;

-- changing q25 and q75 to ints to find IQR for identifying outliers
ALTER TABLE "temp".main.application_train_summary
ALTER COLUMN q25 SET DATA TYPE INTEGER
;

ALTER TABLE "temp".main.application_train_summary
ALTER COLUMN q75 SET DATA TYPE INTEGER
;

-- outlier count
with base as(
select column_name,
	   (q25 - 1.5 * (q75 - q25)) as lower_bound,
	   (q75 + 1.5 * (q75 - q25)) as upper_bound
from "temp".main.application_train_summary
where column_type <> 'VARCHAR'
),
base2 as (
select column_name,
	   column_value
from main.application_train
unpivot include nulls (
column_value 
for column_name in(
	CNT_CHILDREN,
	AMT_INCOME_TOTAL,
	AMT_CREDIT,
	AMT_ANNUITY,
	AMT_GOODS_PRICE,
	REGION_POPULATION_RELATIVE,
	DAYS_BIRTH,
	DAYS_EMPLOYED,
	DAYS_REGISTRATION,
	DAYS_ID_PUBLISH,
	OWN_CAR_AGE,
	EXT_SOURCE_1,
	EXT_SOURCE_2,
	EXT_SOURCE_3,
	APARTMENTS_AVG,
	AMT_REQ_CREDIT_BUREAU_HOUR,
	AMT_REQ_CREDIT_BUREAU_DAY,
	AMT_REQ_CREDIT_BUREAU_WEEK,
	AMT_REQ_CREDIT_BUREAU_MON,
	AMT_REQ_CREDIT_BUREAU_QRT,
	AMT_REQ_CREDIT_BUREAU_YEAR
				)
	)
),
base3 as (
select b.column_name,
	   b.column_value,
	   b2.lower_bound,
	   b2.upper_bound
from base2 b
left join base b2
on b.column_name = b2.column_name
)
select column_name,
	   MAX(lower_bound) as lower_bound,
	   MAX(upper_bound) as upper_bound,
	   sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) as outlier_count,
	   round(100 * sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) / count(*), 2) as pct
from base3
group by base3.column_name 
order by outlier_count desc
;

-- wrong outlier values showing for 
select * from temp.main.application_train_summary
;



---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------


--now the same overview mode for bureau data REGION_POPULATION_RELATIVE, APARTMENTS_AVG because in summary table the q25, 275 values are wrong
create or replace temp table bureau_summary as
summarize
select * from main.bureau
;


select "Row", Description  from main.HomeCredit_columns_description 
where "Table" = 'bureau.csv'
;

select * from main.bureau
;

-- getting null values
select column_name,null_percentage
from "temp".main.bureau_summary
where null_percentage > 0
order by null_percentage desc
;
--every null column here is important, will see later on ho to handle them

-- seeing anaomlies in catgorical columns
select column_name, min, max, approx_unique, null_percentage 
from "temp".main.bureau_summary
where column_type = 'VARCHAR'
;

--seeing subcategories inside each category column
select 'CREDIT_ACTIVE' as category,
		b.CREDIT_ACTIVE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.bureau b
group by b.credit_active
union all
select 'CREDIT_CURRENCY' as category,
		b.CREDIT_CURRENCY as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.bureau b
group by b.CREDIT_CURRENCY
union all
select 'CREDIT_TYPE' as category,
		b.CREDIT_TYPE as sub_category,
		count(*) as total_rows,
		round(100 * count(*) / sum(count(*)) over(), 2) as pct
from main.bureau b 
group by b.CREDIT_TYPE
order by category, pct desc
;

-- shortcut
select category,
	   sub_category,
	   count(*) as total_rows,
	   round(100 * count(*) / sum(count(*)) over(partition by category), 2) as pct
from (unpivot main.bureau
		on
			CREDIT_ACTIVE,
			CREDIT_CURRENCY,
			CREDIT_TYPE
		INTO
			NAME category
			VALUE sub_category
)
group by category, sub_category
order by category, pct desc
;

--No anamolies found for categorical columns

-- now checking for numerical columns
select * 
from "temp".main.bureau_summary
where column_type <> 'VARCHAR'
;

-- changing q25 and q75 to ints to find IQR for identifying outliers
ALTER TABLE "temp".main.bureau_summary
ALTER COLUMN q25 SET DATA TYPE INTEGER
;

ALTER TABLE "temp".main.bureau_summary
ALTER COLUMN q75 SET DATA TYPE INTEGER
;

-- fidning outliers
with base as(
select column_name,
	   q25 - 1.5 * (q75 - q25) as lower_bound,
	   q75 + 1.5 * (q75 - q25) as upper_bound
from "temp".main.bureau_summary
where column_type <> 'VARCHAR'
),
wide_result as(
select sum(case when b.DAYS_CREDIT < dc.lower_bound or b.DAYS_CREDIT > dc.upper_bound then 1 else 0 end) as DAYS_CREDIT_count,
	   sum(case when b.CREDIT_DAY_OVERDUE < cdo.lower_bound or b.CREDIT_DAY_OVERDUE > cdo.upper_bound then 1 else 0 end) as CREDIT_DAY_OVERDUE_count,
	   sum(case when b.DAYS_CREDIT_ENDDATE < dce.lower_bound or b.DAYS_CREDIT_ENDDATE > dce.upper_bound then 1 else 0 end) as DAYS_CREDIT_ENDDATE_count,
	   sum(case when b.DAYS_ENDDATE_FACT < def.lower_bound or b.CREDIT_DAY_OVERDUE > def.upper_bound then 1 else 0 end) as DAYS_ENDDATE_FACT_count,
	   sum(case when b.AMT_CREDIT_MAX_OVERDUE < acmo.lower_bound or b.AMT_CREDIT_MAX_OVERDUE > acmo.upper_bound then 1 else 0 end) as AMT_CREDIT_MAX_OVERDUE_count,
	   sum(case when b.CNT_CREDIT_PROLONG < ccp.lower_bound or b.CNT_CREDIT_PROLONG > ccp.upper_bound then 1 else 0 end) as CNT_CREDIT_PROLONG_count,
	   sum(case when b.AMT_CREDIT_SUM < acs.lower_bound or b.AMT_CREDIT_SUM > acs.upper_bound then 1 else 0 end) as AMT_CREDIT_SUM_count,
	   sum(case when b.AMT_CREDIT_SUM_DEBT < acsd.lower_bound or b.AMT_CREDIT_SUM_DEBT > acsd.upper_bound then 1 else 0 end) as AMT_CREDIT_SUM_DEBT_count,
	   sum(case when b.AMT_CREDIT_SUM_LIMIT < acsl.lower_bound or b.AMT_CREDIT_SUM_LIMIT > acsl.upper_bound then 1 else 0 end) as AMT_CREDIT_SUM_LIMIT_count,
	   sum(case when b.AMT_CREDIT_SUM_OVERDUE < acso.lower_bound or b.AMT_CREDIT_SUM_OVERDUE > acso.upper_bound then 1 else 0 end) as AMT_CREDIT_SUM_OVERDUE_count,
	   sum(case when b.DAYS_CREDIT_UPDATE < dcu.lower_bound or b.DAYS_CREDIT_UPDATE > dcu.upper_bound then 1 else 0 end) as DAYS_CREDIT_UPDATE_count,
	   sum(case when b.AMT_ANNUITY < aa.lower_bound or b.AMT_ANNUITY > aa.upper_bound then 1 else 0 end) as AMT_ANNUITY_count
from main.bureau b
cross join (select lower_bound, upper_bound from base where column_name = 'DAYS_CREDIT') dc
cross join (select lower_bound, upper_bound from base where column_name = 'CREDIT_DAY_OVERDUE') cdo
cross join (select lower_bound, upper_bound from base where column_name = 'DAYS_CREDIT_ENDDATE') dce
cross join (select lower_bound, upper_bound from base where column_name = 'DAYS_ENDDATE_FACT') def
cross join (select lower_bound, upper_bound from base where column_name = 'AMT_CREDIT_MAX_OVERDUE') acmo
cross join (select lower_bound, upper_bound from base where column_name = 'CNT_CREDIT_PROLONG') ccp
cross join (select lower_bound, upper_bound from base where column_name = 'AMT_CREDIT_SUM') acs
cross join (select lower_bound, upper_bound from base where column_name = 'AMT_CREDIT_SUM_DEBT') acsd
cross join (select lower_bound, upper_bound from base where column_name = 'AMT_CREDIT_SUM_LIMIT') acsl
cross join (select lower_bound, upper_bound from base where column_name = 'AMT_CREDIT_SUM_OVERDUE') acso
cross join (select lower_bound, upper_bound from base where column_name = 'DAYS_CREDIT_UPDATE') dcu
cross join (select lower_bound, upper_bound from base where column_name = 'AMT_ANNUITY') aa
)
select * from wide_result
;


-- another shortcut to do above
with base as(
select column_name,
	   q25 - 1.5 * (q75 - q25) as lower_bound,
	   q75 + 1.5 * (q75 - q25) as upper_bound
from "temp".main.bureau_summary
where column_type <> 'VARCHAR'
),
base2 as (
select column_name,
	   column_value
from main.bureau
unpivot include nulls (
column_value 
for column_name in(
	DAYS_CREDIT,
	CREDIT_DAY_OVERDUE,
	DAYS_CREDIT_ENDDATE,
	DAYS_ENDDATE_FACT,
	AMT_CREDIT_MAX_OVERDUE,
	CNT_CREDIT_PROLONG,
	AMT_CREDIT_SUM,
	AMT_CREDIT_SUM_DEBT,
	AMT_CREDIT_SUM_LIMIT,
	AMT_CREDIT_SUM_OVERDUE,
	DAYS_CREDIT_UPDATE,
	AMT_ANNUITY
				)
	)
),
base3 as (
select b.column_name,
	   b.column_value,
	   b2.lower_bound,
	   b2.upper_bound
from base2 b
left join base b2
on b.column_name = b2.column_name
)
select column_name,
		MAX(lower_bound) as lower_bound,
	   MAX(upper_bound) as upper_bound,
	   sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) as outlier_count,
	   round(100 * sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) / count(*), 2) as pct
from base3
group by base3.column_name 
order by outlier_count desc
;
select count(*) from main.bureau b 
;

-- checking anamolies in numerical data
select * from "temp".main.bureau_summary
where column_type <> 'VARCHAR'
;

--3 anamolies found
-- DAYS_CREDIT_UPDATE - -41947, 372
-- AMT_CREDIT_SUM_LIMIT - -586406.115
-- AMT_CREDIT_SUM_DEBT - -4705600.32



----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- doing the same for bureau_balance table

select row,
	   Description
from main.HomeCredit_columns_description hccd
where hccd."Table"  = 'bureau_balance.csv'
;

select * from bureau_balance
;

-- summarising all the columns once 
create or replace temp table bureau_balance_summary as
summarize
select * from bureau_balance
;

select * from "temp".main.bureau_balance_summary
;

-- checking for anamolies in categorical columns
select category,
	   sub_category,
	   count(*) as total_rows,
	   round(100 * count(*) / sum(count(*)) over(partition by category), 2) as pct
from main.bureau_balance bb
unpivot include nulls (
sub_category 
FOR category in (STATUS)
)
group by category, sub_category
order by category, total_rows desc
;

-- An anamoly of X (status) meaning unknown present and is of 22%, will check default rate for this category in comaprison with known values

-- no anamolies found in numerical columns also, just checking for outliers
ALTER TABLE "temp".main.bureau_balance_summary
ALTER COLUMN q25 SET DATA TYPE INTEGER
;

ALTER TABLE "temp".main.bureau_balance_summary
ALTER COLUMN q75 SET DATA TYPE INTEGER
;

with base as(
select column_name,
	   (q25 - 1.5 * (q75 - q25)) as lower_bound,
	   (q75 + 1.5 * (q75 - q25)) as upper_bound
from temp.main.bureau_balance_summary
where column_name = 'MONTHS_BALANCE'
),
base2 as(
select column_name,
	   column_value
from main.bureau_balance
unpivot include nulls(
column_value
for column_name in (MONTHS_BALANCE)
	)
),
base3 as (
select b.column_name,
	   b.column_value,
	   b1.lower_bound,
	   b1.upper_bound
from base2 b
left join base b1
on b.column_name = b1.column_name
)
select column_name,
		MAX(lower_bound) as lower_bound,
	   MAX(upper_bound) as upper_bound,
	   sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) as outlier_count,
	   round(100 * sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) / count(*), 2) as pct
from base3
group by column_name
order by outlier_count desc
;


------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------


-- doing same for credit card balance

select row, hccd.Description  from main.HomeCredit_columns_description hccd
where "Table" = 'credit_card_balance.csv'
;

select * from main.credit_card_balance ccb 
where sk_id_prev = 2562384
;


create or replace temp table credit_card_balance_summary as
summarize
select * from main.credit_card_balance
;



select * from credit_card_balance_summary
;


-- getting an idea of null values
select column_name,null_percentage
from "temp".main.credit_card_balance_summary
where null_percentage > 0
order by null_percentage desc
;

-- null values in below columns all are actually zero but are null for some reason
select * from main.credit_card_balance ccb
where (AMT_DRAWINGS_ATM_CURRENT is NULL or AMT_DRAWINGS_POS_CURRENT is null or CNT_DRAWINGS_OTHER_CURRENT is null or CNT_DRAWINGS_POS_CURRENT is null 
or AMT_DRAWINGS_OTHER_CURRENT is null or
CNT_DRAWINGS_ATM_CURRENT is null)
and AMT_DRAWINGS_CURRENT > 0
;

-- same goes for this AMT_PAYMENT_CURRENT also, it should be zero but got null instead
select * from main.credit_card_balance ccb
where AMT_PAYMENT_CURRENT is null
and ccb.AMT_PAYMENT_TOTAL_CURRENT > 0
;


-- all the null values from below both columns are becuase of first month cycle of card can be replaced by zero
select * from main.credit_card_balance ccb
where AMT_INST_MIN_REGULARITY is null
and ccb.CNT_INSTALMENT_MATURE_CUM is null
;


-- verdict : replace all null columns here with zeroes as thorugh checking has been done

-- seeing anaomlies in catgorical columns
select column_name, min, max, approx_unique, null_percentage 
from "temp".main.credit_card_balance_summary
where column_type = 'VARCHAR'
;

-- checking for anamolies in categorical columns
select category,
	   sub_category,
	   count(*) as total_rows,
	   round(100 * count(*) / sum(count(*)) over(partition by category), 2) as pct
from main.credit_card_balance ccb 
unpivot include nulls (
sub_category 
FOR category in (NAME_CONTRACT_STATUS)
)
group by category, sub_category
order by category, total_rows desc
;
-- no anamolies found in categorical columns

-- checking for anamolies in numerical columns
select column_name,
	   min,
	   q25,
	   q50,
	   q75,
	   max,
	   null_percentage
from "temp".main.credit_card_balance_summary
where column_type <> 'VARCHAR'
;

-- pecuilar cases
select * from main.credit_card_balance ccb 
where AMT_BALANCE = -420250.185
;

select * from main.credit_card_balance ccb 
where AMT_DRAWINGS_ATM_CURRENT = -6827.31
;

select * from main.credit_card_balance ccb 
where AMT_DRAWINGS_CURRENT = -6211.62
;


-- outlier count
ALTER TABLE temp.main.credit_card_balance_summary
ALTER COLUMN q25 set data type integer
;

ALTER TABLE temp.main.credit_card_balance_summary
ALTER COLUMN q75 set data type integer
;

with base as(
select column_name,
	   (q25 - 1.5 * (q75 - q25)) as lower_bound,
	   (q75 + 1.5 * (q75 - q25)) as upper_bound
from "temp".main.credit_card_balance_summary
where column_type <> 'VARCHAR'
),
base2 as(
select column_name,
	   column_value
from main.credit_card_balance
unpivot include nulls(
column_value 
for column_name in(
	MONTHS_BALANCE,
	AMT_BALANCE,
	AMT_CREDIT_LIMIT_ACTUAL,
	AMT_DRAWINGS_ATM_CURRENT,
	AMT_DRAWINGS_CURRENT,
	AMT_DRAWINGS_OTHER_CURRENT,
	AMT_DRAWINGS_POS_CURRENT,
	AMT_INST_MIN_REGULARITY,
	AMT_PAYMENT_CURRENT,
	AMT_PAYMENT_TOTAL_CURRENT,
	AMT_RECEIVABLE_PRINCIPAL,
	AMT_RECIVABLE,
	AMT_TOTAL_RECEIVABLE,
	CNT_DRAWINGS_ATM_CURRENT,
	CNT_DRAWINGS_CURRENT,
	CNT_DRAWINGS_OTHER_CURRENT,
	CNT_DRAWINGS_POS_CURRENT,
	CNT_INSTALMENT_MATURE_CUM,
	SK_DPD,
	SK_DPD_DEF)
	)
),
base3 as(
select b2.column_name,
	   b2.column_value,
	   b.lower_bound,
	   b.upper_bound 
from base2 b2
left join base b
on b.column_name = b2.column_name
)
select column_name,
	   MAX(lower_bound) as lower_bound,
	   MAX(upper_bound) as upper_bound,
	   sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) as outlier_count,
	   round(100 * sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) / count(*), 2) as pct
from base3
group by column_name
order by pct desc
;



------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------


-- doing same for installment_payments

select row, hccd.Description  
from main.HomeCredit_columns_description hccd
where hccd."Table" = 'installments_payments.csv'
;

select * from main.installments_payments ip
;

select * from main.installments_payments ip
where ip.SK_ID_PREV = 1054186
order by ip.NUM_INSTALMENT_NUMBER
;


create or replace temp table installments_payments_summary as
summarize
select * from main.installments_payments
;



select * from "temp".main.installments_payments_summary 
;


-- getting an idea of null values
select column_name,null_percentage
from "temp".main.installments_payments_summary
where null_percentage > 0
order by null_percentage desc
;

-- checking null values
select *
from main.installments_payments ip
where ip.DAYS_ENTRY_PAYMENT is null
;

-- both DAYS_ENTRY_PAYMENT, AMT_PAYMENT are null for same rows meaning for that installment we don't have any details, maybe missed or unpaid installments

-- seeing anaomlies in catgorical coulmns(None)

-- finding outliers count
-- outlier count
ALTER TABLE temp.main.installments_payments_summary
ALTER COLUMN q25 set data type integer
;

ALTER TABLE temp.main.installments_payments_summary
ALTER COLUMN q75 set data type integer
;

with base as(
select column_name,
	   (q25 - 1.5 * (q75 - q25)) as lower_bound,
	   (q75 + 1.5 * (q75 - q25)) as upper_bound
from "temp".main.installments_payments_summary
where column_type <> 'VARCHAR'
),
base2 as(
select column_name,
	   column_value
from main.installments_payments ip 
unpivot include nulls(
column_value 
for column_name in(
	NUM_INSTALMENT_VERSION,
	NUM_INSTALMENT_NUMBER,
	DAYS_INSTALMENT,
	DAYS_ENTRY_PAYMENT,
	AMT_INSTALMENT,
	AMT_PAYMENT)
	)
),
base3 as(
select b2.column_name,
	   b2.column_value,
	   b.lower_bound,
	   b.upper_bound 
from base2 b2
left join base b
on b.column_name = b2.column_name
)
select column_name,
	   MAX(lower_bound) as lower_bound,
	   MAX(upper_bound) as upper_bound,
	   sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) as outlier_count,
	   round(100 * sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) / count(*), 2) as pct
from base3
group by column_name
order by pct desc
;

select * from main.installments_payments ip 
where ip.DAYS_ENTRY_PAYMENT < -3598.5
;
-- outlier found
/*
NUM_INSTALMENT_NUMBER : expected because credit cards have more no.of isntallemnts which skewes the data
* AMT_PAYMENT, AMT_INSTALMENT : high ticket loans skews the data
* NUM_INSTALMENT_VERSION : hgih stress signal because of possible more no.of restructures
* DAYS_ENTRY_PAYMENT : pure garbage value
*/


------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------


-- doing same for pos_cash_baalnce

select row, hccd.Description  
from main.HomeCredit_columns_description hccd
where hccd."Table" = 'POS_CASH_balance.csv'
;

select * from main.POS_CASH_balance pcb 
where pcb.SK_ID_PREV = 1803195
order by MONTHS_BALANCE
;

create or replace temp table POS_CASH_balance_summary as
summarize
select * from main.POS_CASH_balance
;



select * from "temp".main.POS_CASH_balance_summary 
;

-- getting an idea of null values
select column_name,null_percentage
from "temp".main.POS_CASH_balance_summary
where null_percentage > 0
order by null_percentage desc
;

select * from main.POS_CASH_balance pcb
where pcb.CNT_INSTALMENT is not null
and pcb.CNT_INSTALMENT_FUTURE is NULL 
;

with base as(
select pcb.SK_ID_PREV,
	   pcb.MONTHS_BALANCE,
	   pcb.CNT_INSTALMENT,
	   pcb.CNT_INSTALMENT_FUTURE,
	   pcb.NAME_CONTRACT_STATUS,
	   row_number() over(partition by pcb.SK_ID_PREV order by pcb.MONTHS_BALANCE) as row_number
from main.POS_CASH_balance pcb
where pcb.SK_ID_PREV in (select pcb.SK_ID_PREV  from main.POS_CASH_balance pcb
							where pcb.CNT_INSTALMENT is not null
							and pcb.CNT_INSTALMENT_FUTURE is NULL 
						) 
)
select * from base
;

/* Anamolies
* both CNT_INSTALMENT, CNT_INSTALMENT_FUTURE are null:
 * possibility is the status is not active except only one case (1531600: sk_id_prev for this even the status is active no info about cnt_installments maybe unknown)
 * statuses for above are mainly approved, signed, returned to store
 
 * CNT_INSTALMENT is null but CNT_INSTALMENT_FUTURE is not NULL this is where the contract is not active, maybe the credit just got signed or approved like that
 * CNT_INSTALMENT is not null but CNT_INSTALMENT_FUTURE is NULL this is where the contract is not active, maybe the credit just got signed or approved like that or maybe 
 * installment haven't started
 */

-- seeing anaomlies in catgorical columns
select column_name, min, max, approx_unique, null_percentage 
from "temp".main.pos_cash_balance_summary
where column_type = 'VARCHAR'
;

-- checking for anamolies in categorical columns
select category,
	   sub_category,
	   count(*) as total_rows,
	   round(100 * count(*) / sum(count(*)) over(partition by category), 2) as pct
from main.POS_CASH_balance pcb  
unpivot include nulls (
sub_category 
FOR category in (NAME_CONTRACT_STATUS)
)
group by category, sub_category
order by category, total_rows desc
;

select * from main.POS_CASH_balance pcb
where pcb.SK_ID_PREV = 1711630
order by MONTHS_BALANCE
;
/* two cases: 1378042, 1711630 with NAME_CONTRACT_STATUS as XNA because same those 2 rows are for starting payments, the status can be replaced with approved or signed etc
 */

-- seeing anaomlies in numerical columns
select column_name, min, q25, q50, q75, max, approx_unique, null_percentage 
from "temp".main.pos_cash_balance_summary
where column_type <> 'VARCHAR'
;

-- finding outliers count
-- outlier count
ALTER TABLE temp.main.pos_cash_balance_summary
ALTER COLUMN q25 set data type integer
;

ALTER TABLE temp.main.pos_cash_balance_summary
ALTER COLUMN q75 set data type integer
;


with base as(
select column_name,
	   (q25 - 1.5 * (q75 - q25)) as lower_bound,
	   (q75 + 1.5 * (q75 - q25)) as upper_bound
from "temp".main.pos_cash_balance_summary
where column_type <> 'VARCHAR'
),
base2 as(
select column_name,
	   column_value
from main.pos_cash_balance 
unpivot include nulls(
column_value 
for column_name in(
	MONTHS_BALANCE,
	CNT_INSTALMENT,
	CNT_INSTALMENT_FUTURE,
	SK_DPD,
	SK_DPD_DEF)
	)
),
base3 as(
select b2.column_name,
	   b2.column_value,
	   b.lower_bound,
	   b.upper_bound 
from base2 b2
left join base b
on b.column_name = b2.column_name
)
select column_name,
	   MAX(lower_bound) as lower_bound,
	   MAX(upper_bound) as upper_bound,
	   sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) as outlier_count,
	   round(100 * sum(case when column_value < lower_bound or column_value > upper_bound then 1 else 0 end) / count(*), 2) as pct
from base3
group by column_name
order by pct desc
;

select * from main.POS_CASH_balance pcb
where pcb.SK_DPD = 4231
;
/* outliers found
 * CNT_INSTALMENT_FUTURE : expected because for large termed payments if we have the data back from a long time ago then this value will be high
 * CNT_INSTALMENT : expected long termed payments can skew the data
 * SK_DPD : expected but a useful column and we have to use domain knowledge to check which is danger and also based on the months_balance we will have even more
 * info because -1 gives recent dpd and long time ago gives us max dpd
 * same goes for SK_DPD_DEF
*/

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------



