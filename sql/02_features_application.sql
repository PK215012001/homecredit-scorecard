select row, hccd.Description  from main.HomeCredit_columns_description hccd 
where hccd."Table" = 'application_{train|test}.csv'
;


create or replace temp table application_train_summary as
summarize
select * from main.application_train
;

select * from application_train_summary
;

-- creating a modelling ready data
-- replacing sentinal values in days_employed with null and creating a days_employed_anom(anamolity column)
create or replace table feat_application_train as
select * exclude(days_employed),
	   (case when days_employed = 365243 then 1 else 0 end) as days_employed_anom,
	   (case when days_employed = 365243 then null else round(days_employed / -365, 2) end) as employment_years
from main.application_train
;


select days_employed_anom,
	   count(*) as total_rows,
	   min(employment_years) as min_years,
	   max(employment_years) as max_years,
	   avg(fat.employment_years),
	   count(employment_years) as non_null_rows
from main.feat_application_train fat
group by 1
;


-- updating the 4 rows where gender is XNA(unknown) to null
update main.feat_application_train fat
set CODE_GENDER = NULL
where fat.CODE_GENDER = 'XNA'
;


-- updatin organisation_type (XNA) -> Not_Applicable(because they are unemployed or retired)
update main.feat_application_train fat
set organization_type = 'Not_Applicable'
where fat.ORGANIZATION_TYPE = 'XNA'
;

SELECT fat.ORGANIZATION_TYPE,
       count(*) as total_rows
from main.feat_application_train fat
group by 1
;


-- deleting all hosue related columns and replacing them with only one column housing_info

alter table main.feat_application_train
add column has_housing_info INTEGER
;

update main.feat_application_train 
set has_housing_info = case when APARTMENTS_AVG is null then 0 else 1
end
;

SELECT string_agg(column_name, ', ') from information_schema.columns
where table_name = 'application_train'
and (column_name like '%_AVG' or column_name like '%_MODE' or column_name like '%_MEDI')
;

create or replace table feat_application_train as
select * exclude(APARTMENTS_AVG, BASEMENTAREA_AVG, YEARS_BEGINEXPLUATATION_AVG, YEARS_BUILD_AVG, COMMONAREA_AVG, ELEVATORS_AVG, ENTRANCES_AVG, FLOORSMAX_AVG, 
				FLOORSMIN_AVG, LANDAREA_AVG, LIVINGAPARTMENTS_AVG, LIVINGAREA_AVG, NONLIVINGAPARTMENTS_AVG, NONLIVINGAREA_AVG, APARTMENTS_MODE, BASEMENTAREA_MODE, 
				YEARS_BEGINEXPLUATATION_MODE, YEARS_BUILD_MODE, COMMONAREA_MODE, ELEVATORS_MODE, ENTRANCES_MODE, FLOORSMAX_MODE, FLOORSMIN_MODE, LANDAREA_MODE, 
				LIVINGAPARTMENTS_MODE, LIVINGAREA_MODE, NONLIVINGAPARTMENTS_MODE, NONLIVINGAREA_MODE, APARTMENTS_MEDI, BASEMENTAREA_MEDI, YEARS_BEGINEXPLUATATION_MEDI, 
				YEARS_BUILD_MEDI, COMMONAREA_MEDI, ELEVATORS_MEDI, ENTRANCES_MEDI, FLOORSMAX_MEDI, FLOORSMIN_MEDI, LANDAREA_MEDI, LIVINGAPARTMENTS_MEDI, LIVINGAREA_MEDI, 
				NONLIVINGAPARTMENTS_MEDI, NONLIVINGAREA_MEDI, FONDKAPREMONT_MODE, HOUSETYPE_MODE, TOTALAREA_MODE, WALLSMATERIAL_MODE, EMERGENCYSTATE_MODE)
from main.feat_application_train
;

select * from main.feat_application_train fat
;

select row, hccd.Description  from main.HomeCredit_columns_description hccd
where "Table" = 'application_{train|test}.csv'
;

select round(mean(t.AMT_ANNUITY / (t.AMT_INCOME_TOTAL / 12)), 2)as median_income_annuity_ratio
from main.application_train t 
;

-- calculating useful ratios
create or replace table main.feat_application_train as
select *,
		round(amt_annuity / nullif(amt_income_total, 0), 4) as emi_income_ratio,
		round(amt_credit / nullif(amt_annuity, 0), 2) as implied_installments,
		round(amt_credit / nullif(amt_income_total, 0), 2) as credit_income_ratio
from main.feat_application_train
;

select * from main.feat_application_train fat
where emi_income_ratio is null
or implied_installments is null
or credit_income_ratio is null
;


-- little bit of analysis on emi_income_ratio to see distribution
select (case when emi_income_ratio < 0.25 then 'good'
		     when emi_income_ratio >= 0.25 and emi_income_ratio < 0.5 then 'better'
		     when emi_income_ratio >= 0.5 then 'moderate' end) as segmentation,
		count(*) as total_rows,
		round(count(*) * 100 / sum(count(*)) over(), 2) as pct
from main.feat_application_train fat
GROUP by 1
order by pct desc
;

-- little bit of analysis on emi_income_ratio to see distribution
select (case when emi_income_ratio < 0.25 then 'good'
		     when emi_income_ratio >= 0.25 and emi_income_ratio < 0.5 then 'better'
		     when emi_income_ratio >= 0.5 then 'moderate' end) as segmentation,
		count(*) as total_rows,
		round(count(*) * 100 / sum(count(*)) over(), 2) as pct
from main.feat_application_train fat
GROUP by 1
order by pct desc
;


-- converting age into numbers
create or replace table main.feat_application_train as
select * exclude(DAYS_BIRTH),
		round(days_birth / -365, 2) as age_years
from main.feat_application_train
;
		

-- a little analysis
select (case when age_years >= 18 and age_years < 30 then 'young_adults'
		    when age_years >= 30 and age_years < 60 then 'adults'
		    else 'seniors' end) as age_segment,
		count(*) as toal_rows,
		round(count(*) * 100 / sum(count(*)) over()) as pct
from main.feat_application_train fat
group by 1
order by pct desc
;

-- checking employment_age_ratio
create or replace table main.feat_application_train as
select round(fat.employment_years / nullif(fat.age_years, 0), 2) as 'employment_age_ratio'
from main.feat_application_train fat
;

-- little bit analysis on employment_age_ratio
select min(employment_age_ratio) as min_ratio,
	   max(employment_age_ratio) as max_ratio,
	   avg(employment_age_ratio) as avg_ratio,
	   median(employment_age_ratio) as avg_ratio
from main.feat_application_train fat
;
		
