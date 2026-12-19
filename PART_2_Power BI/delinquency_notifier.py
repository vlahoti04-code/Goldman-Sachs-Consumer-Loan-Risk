

import sys
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

# ----------------------------------------------------------------
INPUT_FILE = sys.argv[1] if len(sys.argv) > 1 else "loans_clean.csv"
OUTPUT_CSV = "flagged_loans.csv"
OUTPUT_TXT = "executive_risk_brief.txt"
OUTPUT_PNG = "state_default_heatmap.png"

PTI_LIMIT = 0.15
SUBPRIME_GRADES = ["E", "F", "G"]
RESOLVED_STATUSES = ["Fully Paid", "Charged Off", "Default"]
LATE_STATUS = "Late (31-120 days)"

# ----------------------------------------------------------------
wanted_cols = [
    "loan_id", "loan_status", "funded_amount", "grade", "state",
    "purpose", "installment", "pti", "annual_inc_raw", "annual_inc"
]

df = pd.read_csv(INPUT_FILE, usecols=lambda col: col in wanted_cols)
print("Rows read:", len(df))

df["loan_status"] = df["loan_status"].astype(str).str.strip()
df["state"] = df["state"].fillna("Unknown")

# ----------------------------------------------------------------
if "pti" not in df.columns:
    income = df["annual_inc_raw"] if "annual_inc_raw" in df.columns else df["annual_inc"]
    df["pti"] = df["installment"] * 12 / income.replace(0, np.nan)

if df["pti"].median() > 1:
    df["pti"] = df["pti"] / 100

# ----------------------------------------------------------------
open_loans = df[~df["loan_status"].isin(RESOLVED_STATUSES)].copy()

open_loans["is_late_31_120"] = open_loans["loan_status"] == LATE_STATUS
open_loans["is_stretched_subprime"] = (
    open_loans["grade"].isin(SUBPRIME_GRADES) & (open_loans["pti"] > PTI_LIMIT)
)
flag_mask = open_loans["is_late_31_120"] | open_loans["is_stretched_subprime"]
watchlist = open_loans[flag_mask].copy()

watchlist["severity"] = np.where(
    watchlist["is_late_31_120"] & watchlist["is_stretched_subprime"], 3,
    np.where(watchlist["is_late_31_120"], 2, 1)
)
watchlist["reason"] = np.where(
    watchlist["severity"] == 3, "Severe: 31-120 days late & grade E-G (PTI > 15%)",
    np.where(watchlist["severity"] == 2, "Delinquent: Late (31-120 days)",
             "Elevated: Grade E-G with PTI > 15%")
)
watchlist["pti_pct"] = (watchlist["pti"] * 100).round(1)

# ----------------------------------------------------------------
watchlist = watchlist.sort_values(["severity", "funded_amount"], ascending=[False, False])
export_cols = [
    "loan_id", "severity", "reason", "loan_status", "grade",
    "purpose", "state", "funded_amount", "pti_pct"
]
watchlist[export_cols].to_csv(OUTPUT_CSV, index=False)

# ----------------------------------------------------------------
def summarize_exposure(group_col):
    return (
        watchlist.groupby(group_col)["funded_amount"]
        .agg(loans="count", amount_at_risk="sum")
        .sort_values("amount_at_risk", ascending=False)
    )

by_state = summarize_exposure("state")
by_grade = summarize_exposure("grade")
by_status = summarize_exposure("loan_status")

def format_breakdown(table, top_n=None):
    subset = table.head(top_n) if top_n else table
    lines = [
        f"  {name}: {int(row['loans']):,} loans, ${row['amount_at_risk'] / 1e6:,.1f}M"
        for name, row in subset.iterrows()
    ]
    return "\n".join(lines)

n_open = len(open_loans)
n_watch = len(watchlist)
total_at_risk = watchlist["funded_amount"].sum()

# ----------------------------------------------------------------
brief = f"""PORTFOLIO RISK BRIEF
Source file: {INPUT_FILE}
Criteria: open account in Late (31-120 days), or grade E-G with PTI > {PTI_LIMIT:.0%}.

Open loans: {n_open:,}
Flagged loans: {n_watch:,} ({n_watch / n_open:.1%} of open portfolio)
Funded exposure at risk: ${total_at_risk / 1e6:,.1f}M

By status:
{format_breakdown(by_status)}

By grade:
{format_breakdown(by_grade)}

Top 10 states by exposure:
{format_breakdown(by_state, 10)}
"""

alert_prompt = f"""You are a credit risk analyst drafting a concise weekly brief for portfolio managers.

Definitions: defaults are Charged Off or Default. Watchlist accounts are open loans that are either Late (31-120 days) or in grades E-G with PTI above 15%.

Aggregated figures (no PII):
- Open loans: {n_open:,}
- Flagged loans: {n_watch:,} (${total_at_risk / 1e6:,.1f}M funded)
By status:
{format_breakdown(by_status)}
By grade:
{format_breakdown(by_grade)}
Top 10 states by exposure:
{format_breakdown(by_state, 10)}

Draft ~120 words covering: (1) headline exposure, (2) top two priority grades or states, and (3) three concrete actions for this week. Stick strictly to the numbers above."""

with open(OUTPUT_TXT, "w", encoding="utf-8") as f:
    f.write(brief)
    f.write("\n" + "=" * 60 + "\nAI BRIEFING PROMPT\n" + "=" * 60 + "\n")
    f.write(alert_prompt + "\n")

# ----------------------------------------------------------------
top_states = by_state.head(10).iloc[::-1]
fig, ax = plt.subplots(figsize=(9, 5))
bars = ax.barh(top_states.index, top_states["amount_at_risk"] / 1e6, color="#1F6FD1")
for bar, value in zip(bars, top_states["amount_at_risk"] / 1e6):
    ax.text(value, bar.get_y() + bar.get_height() / 2, f" ${value:,.1f}M", va="center")
ax.set_title("Flagged portfolio: funded exposure by state (top 10)")
ax.set_xlabel("Exposure at risk ($ million)")
ax.set_ylabel("State")
plt.tight_layout()
plt.savefig(OUTPUT_PNG, dpi=150)
plt.close()

print(f"Complete. {n_watch:,} flagged loans, ${total_at_risk / 1e6:,.1f}M at risk.")
print(f"Outputs: {OUTPUT_CSV}, {OUTPUT_TXT}, {OUTPUT_PNG}")
