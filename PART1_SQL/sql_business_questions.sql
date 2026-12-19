# Q-1 Customer demographics by region. For each region, return the number of unique customers, their average annual income, and the share of their loans graded A–B (prime) and E–G (sub-prime). Rank the regions by prime share. 

SELECT sr.region, COUNT(DISTINCT l.customer_id) AS unique_customers,
ROUND(AVG(c.annual_inc), 0) AS avg_annual_income,
ROUND(100 * SUM(l.grade IN ('A','B')) / COUNT(*), 2) AS prime_pct,
ROUND(100 * SUM(l.grade IN ('E','F','G')) / COUNT(*), 2) AS subprime_pct,
RANK() OVER (ORDER BY SUM(l.grade IN ('A','B')) / COUNT(*) DESC) AS prime_rank
FROM loan l
JOIN customer c ON l.customer_id = c.customer_id
JOIN state_region sr ON l.state = sr.state
GROUP BY sr.region
ORDER BY prime_rank;

# Q-2(a) Portfolio health. Return the count and percentage of loans in each loan_status. 
SELECT loan_status, COUNT(*) AS loans, ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM loan), 2) AS pct_of_loans
FROM loan
GROUP BY loan_status
ORDER BY loans DESC;

# Q-2(b) Then calculate the bad-loan rate on all loans and on resolved loans, and explain in one line why the two numbers differ. 
SELECT COUNT(*) AS total_loans,
SUM(loan_status IN ('Charged Off','Default')) AS bad_loans,
SUM(loan_status IN ('Fully Paid','Charged Off','Default')) AS resolved_loans,
ROUND(100 * SUM(loan_status IN ('Charged Off','Default')) / COUNT(*), 2) AS bad_rate_all_loans,
ROUND(100 * SUM(loan_status IN ('Charged Off','Default')) / SUM(loan_status IN ('Fully Paid','Charged Off','Default')), 2) AS bad_rate_resolved
FROM loan;

# Q-3 High-risk loan identification. Flag each loan as High, Medium or Low risk using a CASE rule that combines grade (E–G), income (bottom income band) and loan size (above $20,000) or PTI (above 15%). Return the count, total funded amount and actual bad-loan rate for each flag, to show whether the rule really separates risk. 
WITH flagged AS ( SELECT l.loan_status, l.funded_amount, CASE WHEN l.grade IN ('E','F','G') AND (c.annual_inc < 45000 OR l.loan_amount > 20000 OR l.installment * 12 / c.annual_inc > 0.15)      
THEN 'High'
WHEN l.grade IN ('E','F','G') OR (l.grade IN ('C','D') AND (c.annual_inc < 45000 OR l.loan_amount > 20000 OR l.installment * 12 / c.annual_inc > 0.15)) THEN 'Medium' ELSE 'Low' END AS risk_flag FROM loan l
JOIN customer c ON l.customer_id = c.customer_id
)
SELECT risk_flag,
       COUNT(*) AS loans,
       ROUND(SUM(funded_amount)) AS total_funded,
       SUM(loan_status IN ('Charged Off','Default')) AS bad_loans,
       SUM(loan_status IN ('Fully Paid','Charged Off','Default')) AS resolved_loans,
       ROUND(100 * SUM(loan_status IN ('Charged Off','Default')) / SUM(loan_status IN ('Fully Paid','Charged Off','Default')), 2) AS bad_rate
FROM flagged
GROUP BY risk_flag
ORDER BY FIELD(risk_flag, 'High', 'Medium', 'Low');

# Q-4 Loan performance by state. Among states with at least 500 loans, find the 5 with the lowest bad-loan rate and the 5 with the highest. Compare their average loan amount and average interest rate, and say whether riskier states are being charged more. 
WITH state_stats AS (
  SELECT state,
    COUNT(*) AS loans,
    SUM(loan_status IN ('Charged Off','Default')) AS bad_loans,
    SUM(loan_status IN ('Fully Paid','Charged Off','Default')) AS resolved_loans,
    ROUND(AVG(loan_amount)) AS avg_loan_amount,
    ROUND(100 * AVG(int_rate), 2) AS avg_int_rate
  FROM loan
  GROUP BY state
  HAVING COUNT(*) >= 500
),
rated AS (
  SELECT *, ROUND(100 * bad_loans / resolved_loans, 2) AS bad_rate
  FROM state_stats
),
ranked_states AS (
  SELECT *,
    RANK() OVER (ORDER BY bad_rate) AS low_rank,
    RANK() OVER (ORDER BY bad_rate DESC) AS high_rank
  FROM rated
)
SELECT CASE WHEN low_rank <= 5 THEN 'Lowest 5' ELSE 'Highest 5' END AS grp, state, loans, resolved_loans, bad_rate, avg_loan_amount, avg_int_rate
FROM ranked_states
WHERE low_rank <= 5 OR high_rank <= 5
ORDER BY bad_rate;

# Q-5(a) Yearly loan growth. Return total loans and total funded amount per issue year, with year-over-year growth % from a window function (LAG).  
WITH yearly AS (
  SELECT issue_year,
    COUNT(*) AS total_loans,
    SUM(funded_amount) AS total_funded
  FROM loan
  GROUP BY issue_year
)
SELECT issue_year, total_loans, total_funded,
  ROUND(100 * (total_funded - LAG(total_funded) OVER (ORDER BY issue_year))
    / LAG(total_funded) OVER (ORDER BY issue_year), 2) AS yoy_growth_pct
FROM yearly
ORDER BY issue_year;

# Q5(b) Then find the loan purposes with the fastest growth in funded amount between 2015 and 2019.
WITH purpose_years AS (
  SELECT purpose,
    SUM(IF(issue_year = 2015, funded_amount, 0)) AS funded_2015,
    SUM(IF(issue_year = 2019, funded_amount, 0)) AS funded_2019
  FROM loan
  GROUP BY purpose
)
SELECT purpose, funded_2015, funded_2019,
  ROUND(100 * (funded_2019 - funded_2015) / funded_2015, 1) AS growth_pct
FROM purpose_years
ORDER BY growth_pct DESC;

# Q-6(a) Borrower profile and repayment. Since each customer has only one loan, profile borrowers instead: by home_ownership and by verification_status, return loan count, average loan amount, repayment rate and bad-loan rate. 
SELECT c.home_ownership, COUNT(*) AS loans, ROUND(AVG(l.loan_amount)) AS avg_loan_amount, ROUND(100 * SUM(l.loan_status = 'Fully Paid') / SUM(l.loan_status IN ('Fully Paid','Charged Off','Default')), 2) AS repayment_rate,
ROUND(100 * SUM(l.loan_status IN ('Charged Off','Default')) / SUM(l.loan_status IN ('Fully Paid','Charged Off','Default')), 2) AS bad_rate
FROM loan l
JOIN customer c ON l.customer_id = c.customer_id
GROUP BY c.home_ownership
ORDER BY bad_rate DESC;

# Q-6(b)Explain why verified-income borrowers show a higher bad-loan rate than unverified ones. 
SELECT c.verification_status, COUNT(*) AS loans, ROUND(AVG(l.loan_amount)) AS avg_loan_amount, ROUND(100 * SUM(l.loan_status = 'Fully Paid') / SUM(l.loan_status IN ('Fully Paid','Charged Off','Default')), 2) AS repayment_rate,
ROUND(100 * SUM(l.loan_status IN ('Charged Off','Default')) / SUM(l.loan_status IN ('Fully Paid','Charged Off','Default')), 2) AS bad_rate
FROM loan l
JOIN customer c ON l.customer_id = c.customer_id
GROUP BY c.verification_status
ORDER BY bad_rate DESC;

# Q-7(a) Interest rate analysis. Calculate the average interest rate by grade, by purpose and by region. 
SELECT grade, ROUND(100 * AVG(int_rate), 2) AS avg_int_rate, ROUND(100 * SUM(loan_status IN ('Charged Off','Default')) / SUM(loan_status IN ('Fully Paid','Charged Off','Default')), 2) AS bad_rate
FROM loan
GROUP BY grade
ORDER BY grade;

# Q7(b): Average interest rate by purpose
SELECT purpose, COUNT(*) AS loans, ROUND(100 * AVG(int_rate), 2) AS avg_int_rate
FROM loan
GROUP BY purpose
ORDER BY avg_int_rate DESC;

# Q-7(c) Average interest rate by region
SELECT sr.region, ROUND(100 * AVG(l.int_rate), 2) AS avg_int_rate
FROM loan l
JOIN state_region sr ON l.state = sr.state
GROUP BY sr.region
ORDER BY avg_int_rate DESC;

# Q-8 Loan purpose trends. Rank loan purposes by number of loans and by funded amount, with each purpose's bad-loan rate and share of total principal lost. Name the purposes Goldman Sachs should grow and the ones it should tighten. 
WITH p AS (
  SELECT purpose,
    COUNT(*) AS loans,
    SUM(funded_amount) AS total_funded,
    SUM(loan_status IN ('Charged Off','Default')) AS bad_loans,
    SUM(loan_status IN ('Fully Paid','Charged Off','Default')) AS resolved_loans,
    SUM(CASE WHEN loan_status IN ('Charged Off','Default') THEN funded_amount ELSE 0 END) AS principal_lost
  FROM loan
  GROUP BY purpose
)
SELECT purpose,
  loans,
  RANK() OVER (ORDER BY loans DESC) AS rank_by_loans,
  ROUND(total_funded) AS total_funded,
  RANK() OVER (ORDER BY total_funded DESC) AS rank_by_funded,
  ROUND(100 * bad_loans / resolved_loans, 2) AS bad_rate,
  ROUND(100 * principal_lost / SUM(principal_lost) OVER (), 2) AS pct_of_principal_lost
FROM p
ORDER BY rank_by_funded;

# Q-9 Income vs default. Group borrowers into the five income bands and return, for each band, loan count, average loan amount, average interest rate, average PTI and bad-loan rate. Describe how risk changes as income rises. 
WITH banded AS (
  SELECT l.loan_amount, l.int_rate, l.loan_status,
    l.installment * 12 / c.annual_inc AS pti,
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
SELECT income_band,
  COUNT(*) AS loans,
  ROUND(AVG(loan_amount)) AS avg_loan_amount,
  ROUND(100 * AVG(int_rate), 2) AS avg_int_rate,
  ROUND(100 * AVG(pti), 2) AS avg_pti_pct,
  ROUND(100 * SUM(loan_status IN ('Charged Off','Default'))
    / SUM(loan_status IN ('Fully Paid','Charged Off','Default')), 2) AS bad_rate
FROM banded
GROUP BY income_band
ORDER BY income_band;

# Q-10(a) Delinquent loan monitoring. List every currently delinquent loan (In Grace Period, Late 16–30, Late 31–120), with customer_id, state, grade, loan amount, installment, PTI and status. Rank them within each state by severity (Late 31–120 first) and then by funded amount (DENSE_RANK) 
WITH delinq AS (
  SELECT l.customer_id, l.state, l.grade, l.loan_amount, l.funded_amount, l.installment, ROUND(100 * l.installment * 12 / c.annual_inc, 2) AS pti_pct, l.loan_status,
  CASE l.loan_status
  WHEN 'Late (31-120 days)' THEN 1 
  WHEN 'Late (16-30 days)' THEN 2
  ELSE 3
  END AS severity FROM loan l
  JOIN customer c ON l.customer_id = c.customer_id
  WHERE l.loan_status IN ('In Grace Period', 'Late (16-30 days)', 'Late (31-120 days)')
),
ranked AS (
  SELECT *, DENSE_RANK() OVER (PARTITION BY state ORDER BY severity, funded_amount DESC) AS rnk
  FROM delinq
)
SELECT state, rnk, customer_id, grade, loan_amount, funded_amount, installment, pti_pct, loan_status
FROM ranked
WHERE rnk <= 10
ORDER BY state, rnk;

# Q-10(b) Return the top 10 per state plus the total amount at risk by status. 
SELECT loan_status,
  COUNT(*) AS loans,
  SUM(funded_amount) AS amount_at_risk
FROM loan
WHERE loan_status IN ('In Grace Period', 'Late (16-30 days)', 'Late (31-120 days)')
GROUP BY loan_status
ORDER BY amount_at_risk DESC;
