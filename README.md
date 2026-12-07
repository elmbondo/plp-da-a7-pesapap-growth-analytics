# plp-da-a7-pesapap-growth-analytics
# PesaPap Growth Analytics: SQL, KPIs and an Onboarding Experiment

**Author:** Fidelmah Mbondo
**Cohort:** PLP Data Analytics 1 Million Devs Cohort

## Project summary

PesaPap is a Kenyan digital-payments start-up. The Head of Growth wants a KPI scorecard, answers to specific questions written in SQL, and a recommendation on whether to roll out a simplified sign-up screen that was tested on group B. I built a SQLite database from three CSV files, wrote the queries, calculated the KPIs, segmented users with RFM, built a cohort retention table and analysed the experiment.

## Headline recommendation

**Roll out the simplified sign-up screen, in steps.** Group B converted at 13.8% against 10.5% for group A, a lift of 3.3 percentage points (95% confidence interval 1.0 to 5.7), with a chi-square p-value of 0.006. This is about 25 extra converted users a month, or 8 in the cautious case. Details and caveats are in `reports/growth_memo.md`.

## The tables

| Table | Primary key | Foreign key | One row is |
|---|---|---|---|
| users | user_id | none | One registered user (3,000) |
| transactions | txn_id | user_id references users | One payment (12,000) |
| experiment | user_id | user_id references users | One user in the onboarding test, with group and conversion (3,000) |

## Data validation

3,737 transactions (31.1%) from 1,749 users are dated before the user's signup date. I left them out through a view called `clean_txns` and used that view for every analysis, which leaves 8,263 transactions. The reasons and the cost of this choice are in the notebook.

## Files

| File | What it is |
|---|---|
| `generate_data.py` | The PesaPap generator from the course, unchanged (seed 77) |
| `sql/queries.sql` | The validation query and questions a to h, each with its business question |
| `pesapap_analysis.ipynb` | Builds `pesapap.db`, runs every query, then the KPI scorecard, RFM, cohort retention and the experiment |
| `reports/growth_memo.md` | One-page memo: Result, Impact, Recommendation, Caveats |
| `requirements.txt` | Libraries used |

## How to run

1. Install the libraries: `pip install -r requirements.txt` (and Jupyter, or use VS Code or Colab).
2. Create the data: `python generate_data.py` (writes `users.csv`, `transactions.csv` and `experiment.csv`; these and `pesapap.db` are not committed).
3. Open `pesapap_analysis.ipynb`, restart the kernel and run all cells. Keep `generate_data.py` and the `sql` folder next to the notebook.
