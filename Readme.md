# 🏦 Goldman Sachs Consumer Loan Risk – End-to-End Analytics Capstone Project

![MySQL](https://img.shields.io/badge/MySQL-Database-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)
![Python](https://img.shields.io/badge/Python-Automation-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Generative AI](https://img.shields.io/badge/GenAI-Prompt%20Engineering-111827?style=for-the-badge)

An end-to-end data analytics capstone project analyzing **270,299 US consumer loans (2012–2019)** to evaluate portfolio health, credit risk drivers, regional delinquency patterns, financial performance, and automated weekly risk alerts.

> **Disclaimer:** *Training case study on a practice dataset. Not affiliated with Goldman Sachs.*

---

## 📌 Project Overview & Business Objectives
This project combines **MySQL**, **Power BI**, **Python**, and **Generative AI** to help risk teams answer key business questions:
- What is the true **Bad-Loan Rate** when measured on *resolved* loans versus the full portfolio?
- Which **Credit Grades**, **Income Bands**, **Loan Terms**, and **Purposes** drive the highest default risk?
- Which **States and Regions** carry elevated risk concentrations?
- How does **Scheduled Interest** compare against **Principal Lost**?
- How can **Python & GenAI automation** streamline weekly watchlist alerts without exposing raw borrower PII?

---

## 🛠️ Tech Stack & Tools Used
- **Database & Querying:** MySQL (`loan`, `customer`, `state_region` tables; data cleaning & analytical SQL queries)
- **Visualization & BI:** Power BI Desktop (6-page interactive dashboard, DAX measures, synced slicers, drill-down/drill-through, tooltips, and 12-month forecast)
- **Automation & EDA:** Python (`pandas`, `numpy`, `matplotlib`, `seaborn` – `credit_risk_eda.ipynb`, `delinquency_notifier.py`)
- **Generative AI:** Prompt Engineering (Zero-shot, Role + Context, Few-shot structured output, Text-to-SQL, Executive Summary & Alert generation)

---

## 📊 Key Metrics (KPIs) – Portfolio Summary (2012–2019)
| KPI | Value | Notes |
| :--- | :--- | :--- |
| **Total Loans Issued** | `270,299` | `$4.2bn` total funded amount |
| **Loans Still Current** | `63.06%` | `170,461` open loans (losses not final) |
| **Bad-Loan Rate (Resolved)** | `18.96%` | On `94,224` resolved loans (`6.61%` across all loans) |
| **Average Interest Rate** | `13.08%` | Ranges from `7.24%` (Grade A) to `28.39%` (Grade G) |
| **Estimated Net Revenue** | `~$848.1M` | `$1.2bn` scheduled interest vs `$279.7M` principal lost |

---

## 📑 Project Deliverables & Dashboard Pages

### Part 1: SQL Analysis (`MySQL`)
- `01_data_prep.sql`: Data cleaning, `type` standardization, `STR_TO_DATE` parsing, and type casting.
- `02_risk_insights.sql`: Analytical queries (`Q-1` to `Q-10b`) covering portfolio health, bad-loan rate by grade/term/purpose, high-risk states (500+ loans), and delinquency rankings.

### Part 2: Interactive Power BI Dashboard (6 Pages)
1. **Portfolio Overview** – High-level KPIs, funded trend by quarter, loan status mix, and 36 vs. 60-month comparison.
2. **Customer Risk Analysis** – Bad-loan rate by credit grade, income band, PTI band, home ownership, and verification status.
3. **Loan Performance by Purpose** – Debt consolidation volume leadership, small business risk (`27.19%`), and term risk matrix.
4. **Regional Loan Trends** – 23 high-risk states (500+ loans), regional share of loans vs. share of principal lost.
5. **Repayment & Delinquency** – `$93.4M` at risk across `5,614` delinquent loans (`3,174` late 31–120 days).
6. **Financial Performance & Forecasting** – Scheduled interest vs. principal lost, NPL ratio (`8.0%`), and 12-month forecast.

### Part 3 & 4: EDA, Python Automation & Generative AI
- **`credit_risk_eda.ipynb`:** Merged dataset audit, outlier capping, feature engineering (`PTI`, `is_bad`, `high_risk`), and univariate/bivariate charts.
- **`delinquency_notifier.py`:** Flags open loans that are Late (31–120 days) or Grade E–G with PTI > 15%, outputting `flagged_loans.csv`, `executive_risk_brief.txt` (with a ready-to-paste AI prompt), and `state_default_heatmap.png`.
- **`PART-4_A2_AI_SQL_Queries.sql` & GenAI Notes:** Documents prompt progression, Text-to-SQL verification, executive summary fact-checking, and data-privacy guardrails.

---

## 📂 Repository Structure
```text
Goldman-Sachs-Consumer-Loan-Risk/
├── Readme.md
├── loans_clean.7z
├── PART1_SQL/
│   ├── 01_data_prep.sql
│   ├── 02_risk_insights.sql
│   └── Vaishnavi_Lahoti_PART-1_Sql.pptx
├── PART_2_Power BI/
│   ├── PART-4_A2_AI_SQL_Queries.sql
│   ├── Vaishnavi_Lahoti_PART-2_PowerBI_...
│   ├── Vaishnavi_Lahoti_Part 4 Generative...
│   ├── delinquency_notifier.py
│   ├── executive_risk_brief.txt
│   └── state_default_heatmap.png
└── Output_files_PART3_PART4/
    ├── Consumer Loan Risk Findings Report...
    ├── credit_risk_eda.ipynb
    ├── flagged_loans.csv
    └── project_checklist.docx
```
> **Dataset Note:** Large raw/cleaned CSV extracts (`loan.csv`, `customer.csv`, `state_region.csv`, `loans_clean.csv`) are archived as `loans_clean.7z`.

---

## 👩‍💻 Author
**Vaishnavi Nitin Lahoti**  
*Data Analytics Enthusiast | BCA Graduate*  
- GitHub: [@vlahoti04-code](https://github.com/vlahoti04-code)
