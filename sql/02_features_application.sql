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
	   count(employment_years) as non_null_rows
from main.feat_application_train fat
group by 1
;


-- updating the 4 rows where gender is XNA(unknown) to null
update main.feat_application_train fat
set CODE_GENDER = NULL
where fat.CODE_GENDER = 'XNA'
;


select code_gender,
	   count(*) as total_rows
from main.feat_application_train fat
group by 1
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
