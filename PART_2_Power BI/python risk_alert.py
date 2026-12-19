

import sys                     
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")           
import matplotlib.pyplot as plt

# ---------------------------------------------------------------- 
INPUT_FILE = sys.argv[1] if len(sys.argv) > 1 else "loans_clean.csv"
PTI_LIMIT = 0.15                              
SUBPRIME = ["E", "F", "G"]                  
RESOLVED = ["Fully Paid", "Charged Off", "Default"]   
LATE_STATUS = "Late (31-120 days)"

# ---------------------------------------------------------------- 
wanted = ["loan_id", "loan_status", "funded_amount", "grade", "state",
          "purpose", "installment", "pti", "annual_inc_raw", "annual_inc"]

df = pd.read_csv(INPUT_FILE, usecols=lambda col: col in wanted)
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
open_loans = df[~df["loan_status"].isin(RESOLVED)].copy()

open_loans["is_late_31_120"] = open_loans["loan_status"] == LATE_STATUS
open_loans["is_stretched_subprime"] = (open_loans["grade"].isin(SUBPRIME)
                                       & (open_loans["pti"] > PTI_LIMIT))
flag = open_loans["is_late_31_120"] | open_loans["is_stretched_subprime"]
watch = open_loans[flag].copy()


watch["severity"] = np.where(watch["is_late_31_120"] & watch["is_stretched_subprime"], 3,
                    np.where(watch["is_late_31_120"], 2, 1))
watch["reason"] = np.where(watch["severity"] == 3, "Late 31-120 and grade E-G with PTI above 15%",
                  np.where(watch["severity"] == 2, "Late 31-120",
                           "Grade E-G with PTI above 15%"))
watch["pti_pct"] = (watch["pti"] * 100).round(1)

# ---------------------------------------------------------------- 
watch = watch.sort_values(["severity", "funded_amount"], ascending=[False, False])
cols = ["loan_id", "severity", "reason", "loan_status", "grade", "purpose",
        "state", "funded_amount", "pti_pct"]
watch[cols].to_csv("high_risk_watchlist.csv", index=False)

# ---------------------------------------------------------------- 
def totals(by):
    t = (watch.groupby(by)["funded_amount"].agg(loans="count", amount_at_risk="sum")
              .sort_values("amount_at_risk", ascending=False))
    return t

by_state = totals("state")
by_grade = totals("grade")
by_status = totals("loan_status")

def table_text(t, top=None):
    t = t.head(top) if top else t
    lines = []
    for name, row in t.iterrows():
        lines.append(f"  {name}: {int(row['loans']):,} loans, ${row['amount_at_risk'] / 1e6:,.1f}M")
    return "\n".join(lines)

n_open = len(open_loans)
n_watch = len(watch)
amount = watch["funded_amount"].sum()

# ---------------------------------------------------------------- 
summary = f"""RISK SUMMARY
Input file: {INPUT_FILE}
Rule: open loan that is Late (31-120 days), or grade E-G with PTI above {PTI_LIMIT:.0%}.

Open loans: {n_open:,}
On the watchlist: {n_watch:,} loans ({n_watch / n_open:.1%} of open loans)
Funded amount at risk: ${amount / 1e6:,.1f}M

By status:
{table_text(by_status)}

By grade:
{table_text(by_grade)}

By state (top 10 by amount at risk):
{table_text(by_state, 10)}
"""

prompt = f"""You are a risk analyst writing a short weekly alert for loan officers at a US consumer lender.

Definitions: a bad loan is Charged Off or Default. A loan is on the watchlist if it is open and either Late (31-120 days), or grade E to G with a payment-to-income ratio above 15%.

This week's totals (aggregated, no borrower data):
- Open loans: {n_open:,}
- Watchlist loans: {n_watch:,}, with ${amount / 1e6:,.1f}M funded
By status:
{table_text(by_status)}
By grade:
{table_text(by_grade)}
Top 10 states by amount at risk:
{table_text(by_state, 10)}

Write an alert of about 120 words with: (1) the headline number, (2) the two states or grades that need attention first, and (3) three actions for this week. Use only the numbers above and do not invent any."""

with open("risk_summary.txt", "w", encoding="utf-8") as f:
    f.write(summary)
    f.write("\n" + "=" * 60 + "\nREADY-TO-PASTE AI PROMPT\n" + "=" * 60 + "\n")
    f.write(prompt + "\n")

# ---------------------------------------------------------------- 
top = by_state.head(10).iloc[::-1]          
fig, ax = plt.subplots(figsize=(9, 5))
bars = ax.barh(top.index, top["amount_at_risk"] / 1e6, color="#1F6FD1")
for bar, value in zip(bars, top["amount_at_risk"] / 1e6):
    ax.text(value, bar.get_y() + bar.get_height() / 2, f" ${value:,.1f}M", va="center")
ax.set_title("Watchlist: funded amount at risk by state (top 10)")
ax.set_xlabel("Funded amount at risk ($ million)")
ax.set_ylabel("State")
plt.tight_layout()
plt.savefig("risk_by_state.png", dpi=150)
plt.close()

print(f"Done. {n_watch:,} watchlist loans, ${amount / 1e6:,.1f}M at risk.")
print("Files written: high_risk_watchlist.csv, risk_summary.txt, risk_by_state.png")
