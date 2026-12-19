-- ============================================================================
-- Project: Consumer Loan Risk Analytics
-- Script : 02_risk_insights.sql
-- Purpose: Complete Q-1 to Q-10b queries (regional profile, defaults, risk tiers, delinquency)
-- ============================================================================

-- Q-1 Customer demographics by region.
-- For each region, return the number of unique customers, their average annual income,
-- and the share of their loans graded A-B (prime) and E-G (sub-prime). Rank the regions by prime share.
SELECT
    sr.region,
    COUNT(DISTINCT l.customer_id) AS unique_borrowers,
    ROUND(AVG(c.annual_inc), 0) AS avg_annual_income,
    ROUND(100 * SUM(l.grade IN ('A', 'B')) / COUNT(*), 2) AS prime_share_pct,
    ROUND(100 * SUM(l.grade IN ('E', 'F', 'G')) / COUNT(*), 2) AS subprime_share_pct,
    RANK() OVER (ORDER BY SUM(l.grade IN ('A', 'B')) / COUNT(*) DESC) AS prime_rank
FROM loan l
JOIN customer c ON l.customer_id = c.customer_id
JOIN state_region sr ON l.state = sr.state
GROUP BY sr.region
ORDER BY prime_rank;

-- Q-2(a) Portfolio health.
-- Return the count and percentage of loans in each loan_status.
SELECT
    loan_status,
    COUNT(*) AS loan_count,
    ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM loan), 2) AS share_pct
FROM loan
GROUP BY loan_status
ORDER BY loan_count DESC;

-- Q-2(b) Bad-loan rate on all loans vs. resolved loans.
SELECT
    COUNT(*) AS total_loans,
    SUM(loan_status IN ('Charged Off', 'Default')) AS default_loans,
    SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')) AS resolved_loans,
    ROUND(100 * SUM(loan_status IN ('Charged Off', 'Default')) / COUNT(*), 2) AS default_rate_all_pct,
    ROUND(
        100 * SUM(loan_status IN ('Charged Off', 'Default'))
        / SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')),
        2
    ) AS default_rate_resolved_pct
FROM loan;

-- Q-3 High-risk loan identification.
-- Flag each loan as High, Medium, or Low risk using grade (E-G), income (< 45k),
-- loan size (> $20,000), or PTI (> 15%), and compare count, funded total, and bad-loan rate.
WITH risk_scored AS (
    SELECT
        l.loan_status,
        l.funded_amount,
        CASE
            WHEN l.grade IN ('E', 'F', 'G')
                 AND (c.annual_inc < 45000 OR l.loan_amount > 20000 OR l.installment * 12 / c.annual_inc > 0.15)
                THEN 'High'
            WHEN l.grade IN ('E', 'F', 'G')
                 OR (l.grade IN ('C', 'D') AND (c.annual_inc < 45000 OR l.loan_amount > 20000 OR l.installment * 12 / c.annual_inc > 0.15))
                THEN 'Medium'
            ELSE 'Low'
        END AS risk_tier
    FROM loan l
    JOIN customer c ON l.customer_id = c.customer_id
)
SELECT
    risk_tier,
    COUNT(*) AS loan_count,
    ROUND(SUM(funded_amount)) AS funded_total,
    SUM(loan_status IN ('Charged Off', 'Default')) AS default_loans,
    SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')) AS resolved_loans,
    ROUND(
        100 * SUM(loan_status IN ('Charged Off', 'Default'))
        / SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')),
        2
    ) AS default_rate_pct
FROM risk_scored
GROUP BY risk_tier
ORDER BY FIELD(risk_tier, 'High', 'Medium', 'Low');

-- Q-4 Loan performance by state.
-- Among states with at least 500 loans, return the 5 lowest and 5 highest bad-loan rates,
-- with average loan amount and average interest rate.
WITH state_metrics AS (
    SELECT
        state,
        COUNT(*) AS loan_count,
        SUM(loan_status IN ('Charged Off', 'Default')) AS default_loans,
        SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')) AS resolved_loans,
        ROUND(AVG(loan_amount)) AS avg_loan_size,
        ROUND(100 * AVG(int_rate), 2) AS avg_apr_pct
    FROM loan
    GROUP BY state
    HAVING COUNT(*) >= 500
),
state_rates AS (
    SELECT
        *,
        ROUND(100 * default_loans / resolved_loans, 2) AS default_rate_pct
    FROM state_metrics
),
state_ranks AS (
    SELECT
        *,
        RANK() OVER (ORDER BY default_rate_pct) AS lowest_rank,
        RANK() OVER (ORDER BY default_rate_pct DESC) AS highest_rank
    FROM state_rates
)
SELECT
    CASE WHEN lowest_rank <= 5 THEN 'Lowest 5' ELSE 'Highest 5' END AS cohort,
    state,
    loan_count,
    resolved_loans,
    default_rate_pct,
    avg_loan_size,
    avg_apr_pct
FROM state_ranks
WHERE lowest_rank <= 5 OR highest_rank <= 5
ORDER BY default_rate_pct;

-- Q-5(a) Yearly loan growth.
-- Return total loans and total funded amount per issue year, with YoY growth % via LAG().
WITH annual_volume AS (
    SELECT
        issue_year,
        COUNT(*) AS loan_count,
        SUM(funded_amount) AS funded_total
    FROM loan
    GROUP BY issue_year
)
SELECT
    issue_year,
    loan_count,
    funded_total,
    ROUND(
        100 * (funded_total - LAG(funded_total) OVER (ORDER BY issue_year))
        / LAG(funded_total) OVER (ORDER BY issue_year),
        2
    ) AS yoy_growth_pct
FROM annual_volume
ORDER BY issue_year;

-- Q-5(b) Purpose growth between 2015 and 2019.
WITH purpose_span AS (
    SELECT
        purpose,
        SUM(IF(issue_year = 2015, funded_amount, 0)) AS funded_2015,
        SUM(IF(issue_year = 2019, funded_amount, 0)) AS funded_2019
    FROM loan
    GROUP BY purpose
)
SELECT
    purpose,
    funded_2015,
    funded_2019,
    ROUND(100 * (funded_2019 - funded_2015) / NULLIF(funded_2015, 0), 1) AS growth_pct
FROM purpose_span
ORDER BY growth_pct DESC;

-- Q-6(a) Borrower profile and repayment by home_ownership.
SELECT
    c.home_ownership,
    COUNT(*) AS loan_count,
    ROUND(AVG(l.loan_amount)) AS avg_loan_size,
    ROUND(100 * SUM(l.loan_status = 'Fully Paid') / SUM(l.loan_status IN ('Fully Paid', 'Charged Off', 'Default')), 2) AS payoff_rate_pct,
    ROUND(100 * SUM(l.loan_status IN ('Charged Off', 'Default')) / SUM(l.loan_status IN ('Fully Paid', 'Charged Off', 'Default')), 2) AS default_rate_pct
FROM loan l
JOIN customer c ON l.customer_id = c.customer_id
GROUP BY c.home_ownership
ORDER BY default_rate_pct DESC;

-- Q-6(b) Borrower profile and repayment by verification_status.
SELECT
    c.verification_status,
    COUNT(*) AS loan_count,
    ROUND(AVG(l.loan_amount)) AS avg_loan_size,
    ROUND(100 * SUM(l.loan_status = 'Fully Paid') / SUM(l.loan_status IN ('Fully Paid', 'Charged Off', 'Default')), 2) AS payoff_rate_pct,
    ROUND(100 * SUM(l.loan_status IN ('Charged Off', 'Default')) / SUM(l.loan_status IN ('Fully Paid', 'Charged Off', 'Default')), 2) AS default_rate_pct
FROM loan l
JOIN customer c ON l.customer_id = c.customer_id
GROUP BY c.verification_status
ORDER BY default_rate_pct DESC;

-- Q-7(a) Interest rate and default rate by grade.
SELECT
    l.grade,
    ROUND(100 * AVG(l.int_rate), 2) AS avg_apr_pct,
    ROUND(100 * SUM(l.loan_status IN ('Charged Off', 'Default')) / SUM(l.loan_status IN ('Fully Paid', 'Charged Off', 'Default')), 2) AS default_rate_pct
FROM loan l
GROUP BY l.grade
ORDER BY l.grade;

-- Q-7(b) Average interest rate by purpose.
SELECT
    purpose,
    COUNT(*) AS loan_count,
    ROUND(100 * AVG(int_rate), 2) AS avg_apr_pct
FROM loan
GROUP BY purpose
ORDER BY avg_apr_pct DESC;

-- Q-7(c) Average interest rate by region.
SELECT
    sr.region,
    ROUND(100 * AVG(l.int_rate), 2) AS avg_apr_pct
FROM loan l
JOIN state_region sr ON l.state = sr.state
GROUP BY sr.region
ORDER BY avg_apr_pct DESC;

-- Q-8 Loan purpose trends: rank by loan count and funded amount, bad-loan rate, and share of principal lost.
WITH purpose_summary AS (
    SELECT
        purpose,
        COUNT(*) AS loan_count,
        SUM(funded_amount) AS funded_total,
        SUM(loan_status IN ('Charged Off', 'Default')) AS default_loans,
        SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')) AS resolved_loans,
        SUM(CASE WHEN loan_status IN ('Charged Off', 'Default') THEN funded_amount ELSE 0 END) AS principal_lost
    FROM loan
    GROUP BY purpose
)
SELECT
    purpose,
    loan_count,
    RANK() OVER (ORDER BY loan_count DESC) AS rank_by_count,
    ROUND(funded_total) AS funded_total,
    RANK() OVER (ORDER BY funded_total DESC) AS rank_by_funded,
    ROUND(100 * default_loans / resolved_loans, 2) AS default_rate_pct,
    ROUND(100 * principal_lost / NULLIF(SUM(principal_lost) OVER (), 0), 2) AS loss_share_pct
FROM purpose_summary
ORDER BY rank_by_funded;

-- Q-9 Income vs. default across 5 income bands.
WITH income_tiers AS (
    SELECT
        l.loan_amount,
        l.int_rate,
        l.loan_status,
        l.installment * 12 / c.annual_inc AS pti_ratio,
        CASE
            WHEN c.annual_inc < 45000 THEN '1. Under 45k'
            WHEN c.annual_inc < 60000 THEN '2. 45k-60k'
            WHEN c.annual_inc < 75000 THEN '3. 60k-75k'
            WHEN c.annual_inc < 100000 THEN '4. 75k-100k'
            ELSE '5. 100k and above'
        END AS income_band
    FROM loan l
    JOIN customer c ON l.customer_id = c.customer_id
)
SELECT
    income_band,
    COUNT(*) AS loan_count,
    ROUND(AVG(loan_amount)) AS avg_loan_size,
    ROUND(100 * AVG(int_rate), 2) AS avg_apr_pct,
    ROUND(100 * AVG(pti_ratio), 2) AS avg_pti_pct,
    ROUND(
        100 * SUM(loan_status IN ('Charged Off', 'Default'))
        / SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')),
        2
    ) AS default_rate_pct
FROM income_tiers
GROUP BY income_band
ORDER BY income_band;

-- Q-10(a) Delinquent loan monitoring: top 10 per state ranked by severity and funded amount (DENSE_RANK).
WITH delinquent_loans AS (
    SELECT
        l.customer_id,
        l.state,
        l.grade,
        l.loan_amount,
        l.funded_amount,
        l.installment,
        ROUND(100 * l.installment * 12 / c.annual_inc, 2) AS pti_pct,
        l.loan_status,
        CASE l.loan_status
            WHEN 'Late (31-120 days)' THEN 1
            WHEN 'Late (16-30 days)' THEN 2
            ELSE 3
        END AS severity_rank
    FROM loan l
    JOIN customer c ON l.customer_id = c.customer_id
    WHERE l.loan_status IN ('In Grace Period', 'Late (16-30 days)', 'Late (31-120 days)')
),
ranked_delinquencies AS (
    SELECT
        *,
        DENSE_RANK() OVER (PARTITION BY state ORDER BY severity_rank, funded_amount DESC) AS state_rank
    FROM delinquent_loans
)
SELECT
    state,
    state_rank,
    customer_id,
    grade,
    loan_amount,
    funded_amount,
    installment,
    pti_pct,
    loan_status
FROM ranked_delinquencies
WHERE state_rank <= 10
ORDER BY state, state_rank;

-- Q-10(b) Total amount at risk by delinquency status.
SELECT
    loan_status,
    COUNT(*) AS loan_count,
    SUM(funded_amount) AS exposure_amount
FROM loan
WHERE loan_status IN ('In Grace Period', 'Late (16-30 days)', 'Late (31-120 days)')
GROUP BY loan_status
ORDER BY exposure_amount DESC;
```[cite: 13]

