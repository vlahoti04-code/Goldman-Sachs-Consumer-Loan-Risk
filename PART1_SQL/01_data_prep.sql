-- ============================================================================
-- Project: Consumer Loan Risk Analytics
-- Script : 01_data_prep.sql
-- Purpose: Standardize categorical text, dates, and numeric fields in `loan`
-- ============================================================================

USE gs_loans;
SET SQL_SAFE_UPDATES = 0;

-- 1. Baseline Audit (Pre-cleaning snapshot)
SELECT type COLLATE utf8mb4_bin AS type_raw, COUNT(*) AS loans
FROM loan
GROUP BY type_raw;

SELECT issue_d, issue_year, term
FROM loan
LIMIT 5;

-- 2. Standardize `type` labels (case-insensitive mapping)
UPDATE loan
SET type = CASE
    WHEN UPPER(type) = 'INDIVIDUAL'              THEN 'Individual'
    WHEN UPPER(type) IN ('JOINT', 'JOINT APP')   THEN 'Joint'
    WHEN UPPER(type) = 'DIRECT_PAY'              THEN 'Direct Pay'
    ELSE type
END;

-- 3. Convert `issue_d` string ('Jun-13') to DATE format (2013-06-01)
UPDATE loan
SET issue_d = STR_TO_DATE(CONCAT('01-', issue_d), '%d-%b-%y');

ALTER TABLE loan
MODIFY issue_d DATE;

-- 4. Cast `issue_year` from decimal to INT
ALTER TABLE loan
MODIFY issue_year INT;

-- 5. Strip text from `term` ('36 months' -> 36) and cast to INT
UPDATE loan
SET term = TRIM(REPLACE(term, 'months', ''));

ALTER TABLE loan
MODIFY term INT;

-- 6. Post-cleaning Validation
SELECT type COLLATE utf8mb4_bin AS type_clean, COUNT(*) AS loans
FROM loan
GROUP BY type_clean;

SELECT issue_d, issue_year, term
FROM loan
LIMIT 5;

SELECT COUNT(*) AS null_dates
FROM loan
WHERE issue_d IS NULL;
```[cite: 13]

### GitHub वर कसं अपडेट करायचं?
1. **`PART1_SQL`** फोल्डरमध्ये **`cleaning.sql`** उघड.
2. उजव्या बाजूच्या पेन्सिल आयकॉन (**Edit this file**) वर क्लिक कर.
3. वरती फाईलचं नाव बदलून **`01_data_prep.sql`** कर आणि आतील जुना कोड काढून हा नवीन कोड पेस्ट कर.
4. हिरव्या **`Commit changes...`** बटणावर क्लिक कर.

यानंतर **`02_risk_insights.sql`** (`sql_business_questions.sql`) चाही कोड असाच क्लीन करून हवा असेल तर इथे पेस्ट कर, लगेच करून देतो!
