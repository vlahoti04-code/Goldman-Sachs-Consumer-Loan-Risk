# Part 4 A2: queries written by AI, run and checked by me against Part 1 results


#1(a)
SELECT loan_status, COUNT(*) AS loan_count, ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_loans
FROM loan
GROUP BY loan_status
ORDER BY loan_count DESC;

#1(b)
SELECT COUNT(*) AS total_loans, SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')) AS resolved_loans,
SUM(loan_status IN ('Charged Off', 'Default')) AS bad_loans, ROUND(100.0 * SUM(loan_status IN ('Charged Off', 'Default'))/ COUNT(*), 2) AS bad_rate_all_pct,
ROUND(100.0 * SUM(loan_status IN ('Charged Off', 'Default')) / NULLIF(SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')), 0), 2) AS bad_rate_resolved_pct
FROM loan;

#2
SELECT
    grade,
    COUNT(*) AS total_loans,
    ROUND(100 * AVG(int_rate), 2) AS avg_int_rate_pct,
    ROUND(100.0 * SUM(loan_status IN ('Charged Off', 'Default'))
          / NULLIF(SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')), 0), 2)
          AS bad_rate_pct
FROM loan
GROUP BY grade
ORDER BY grade;

#3
WITH state_stats AS (
    SELECT
        state,
        COUNT(*) AS total_loans,
        SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')) AS resolved_loans,
        100.0 * SUM(loan_status IN ('Charged Off', 'Default'))
            / NULLIF(SUM(loan_status IN ('Fully Paid', 'Charged Off', 'Default')), 0)
            AS bad_rate
    FROM loan
    WHERE state IS NOT NULL
    GROUP BY state
    HAVING COUNT(*) >= 500
),
ranked AS (
    SELECT
        state, total_loans, resolved_loans, bad_rate,
        ROW_NUMBER() OVER (ORDER BY bad_rate DESC, state) AS high_rank,
        ROW_NUMBER() OVER (ORDER BY bad_rate ASC, state) AS low_rank
    FROM state_stats
    WHERE bad_rate IS NOT NULL
)
SELECT CASE WHEN high_rank <= 5 THEN 'Highest 5' ELSE 'Lowest 5' END AS risk_group, state, total_loans, resolved_loans, ROUND(bad_rate, 2) AS bad_rate_pct
FROM ranked
WHERE high_rank <= 5 OR low_rank <= 5
ORDER BY bad_rate DESC, state;


