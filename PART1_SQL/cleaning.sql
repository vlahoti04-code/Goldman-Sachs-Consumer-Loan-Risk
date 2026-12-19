USE gs_loans;
SET SQL_SAFE_UPDATES = 0;

-- BEFORE: how the data looks now (screenshot these for your PPT)
SELECT type COLLATE utf8mb4_bin AS type_raw, COUNT(*) AS loans FROM loan GROUP BY type_raw;
SELECT issue_d, issue_year, term FROM loan LIMIT 5;

-- CLEAN 1: type -> one spelling per group
UPDATE loan
SET type = CASE
    WHEN UPPER(type) = 'INDIVIDUAL'            THEN 'Individual'
    WHEN UPPER(type) IN ('JOINT', 'JOINT APP') THEN 'Joint'
    WHEN UPPER(type) = 'DIRECT_PAY'            THEN 'Direct Pay'
    ELSE type END;

-- CLEAN 2: issue_d text ('Jun-13') -> real DATE (2013-06-01)
UPDATE loan SET issue_d = STR_TO_DATE(CONCAT('01-', issue_d), '%d-%b-%y');
ALTER TABLE loan MODIFY issue_d DATE;

-- CLEAN 3: issue_year 2013.00 -> INT 2013
ALTER TABLE loan MODIFY issue_year INT;

-- CLEAN 4: term ' 36 months' -> number 36
UPDATE loan SET term = TRIM(REPLACE(term, 'months', ''));
ALTER TABLE loan MODIFY term INT;

-- AFTER: check the result
SELECT type COLLATE utf8mb4_bin AS type_clean, COUNT(*) AS loans FROM loan GROUP BY type_clean;
SELECT issue_d, issue_year, term FROM loan LIMIT 5;
SELECT COUNT(*) AS null_dates FROM loan WHERE issue_d IS NULL;

