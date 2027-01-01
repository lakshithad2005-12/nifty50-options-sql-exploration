# NIFTY 50 Options Data Exploration Using SQL

A beginner SQL project that explores one complete weekly NIFTY 50 options expiry (4 January 2024) using minute-level data. It focuses on **data-quality checking** and **clear, honest interpretation**, not on trading signals.

Built entirely on an Android phone: Termux + Python for data preparation, SQLite (MAITBOX online editor) for analysis.

## Scope (read this first)
- **One expiry**: 4 Jan 2024, with trading days 1-4 Jan 2024.
- **53,991 one-minute rows**, 20 strikes, calls (CE) and puts (PE).
- This is **not** the whole NIFTY options market. Findings describe this sample only.

## Data
- Dataset: *NIFTY 50 Weekly Options 1-Minute OHLCV + OI* on Kaggle (`npartha/nifty50-options-1m`). The licence is listed as "other", so **the data files are not included in this repository**. Download them from Kaggle.
- `volume` is documented as contracts traded in the minute (per-minute, not cumulative). The size of the numbers suggests it may be quantity in units, so no lot or rupee conversions are made.
- The spot (index) file is documented as ending at 15:15 each day, while options run to 15:29.

## How the dataset was prepared
My first sample was the **first 50,000 rows**. That was a mistake: the file is ordered with all CE rows first, then PE rows, so the sample had every call but only part of the puts (4 PE strikes missing entirely). It also produced a misleading "PE volume is higher" result. I rebuilt the dataset as **every row of the 4 Jan 2024 expiry** (53,991 rows) using `scripts/extract_expiry.py`.

## SQL techniques used
Aggregations (`COUNT`, `SUM`, `AVG`, `MIN`, `MAX`), `GROUP BY`, `HAVING`, `CASE WHEN`, CTEs (`WITH`), window functions (`RANK`, `LAG`, `SUM() OVER`), `INNER JOIN` and `LEFT JOIN` with the index price table, string/date functions.

## Key findings (this sample only)
| # | Finding |
|---|---|
| 1 | After excluding one corrupt row, **CE and PE volume are almost equal** (10.51B vs 10.34B). |
| 2 | **Expiry day (4 Jan) had 62% of the 4-day volume**, although it had fewer contracts (34 vs 38 earlier). |
| 3 | Activity per minute was highest in the **last 30 minutes (15:00-15:29)** and in the opening hour. |
| 4 | Volume sat near the money: **ATM share rose from 28-33% (1-3 Jan) to 50% on expiry day**; ITM share was low (6-14%). |
| 5 | Largest single minute: 69,172,450 at the 21,650 CE, 15:00 on expiry day (a genuine spike, neighbouring minutes are also very high). |
| 6 | On expiry day the index traded in its narrowest range of the four days (about 90 points), and the most-traded strikes were close to the index level. |

Full tables are in [`results/RESULTS.md`](results/RESULTS.md).

## Data-quality work
- No NULLs in datetime, close, volume or OI.
- **1 negative volume** (-4,259,883,546, 21,650 CE, 15:11 on 4 Jan). Neighbouring minutes are normal. Adding 2^32 gives 35,083,750, which fits the neighbours, consistent with a 32-bit overflow. **This is a clue, not a proven cause.** The row was excluded from volume totals and not deleted.
- **1,409 zero-volume rows** (2.6%). 98.3% of them are flat bars (open = high = low = close), which looks like no-trade minutes with the price carried forward. Their prices are not real traded prices. They cluster in a few far-from-the-money contracts.
- **9 missing minutes** in total (two contract-days of 144, both on 1 Jan). Coverage is otherwise complete.
- Volume is per-minute: it fell versus the previous minute 51% of the time, which cumulative volume would almost never do.

## Verification
All queries were run in SQLite (MAITBOX online editor) on an Android phone. The key outputs (row counts, volume totals, join matches, moneyness shares, data-quality counts) were also cross-checked against a separate recomputation from the source file, and they matched.

## Limitations
- One expiry and four days: patterns may not hold in other weeks.
- Volume units are not fully documented.
- The spot join covers 96.3% of rows and 91-96% of each day's volume (09:15-15:15 only).
- Daily totals are not perfectly like-for-like because the number of contracts differs by day.
- "ATM" (strike within 50 points of the index) is my own working definition.
- No price-direction, sentiment or profitability conclusions are drawn.

## Repository structure
```
nifty50-options-sql-exploration/
├── README.md
├── .gitignore
├── sql/NIFTY50_Options_Analysis.sql
├── scripts/extract_expiry.py
├── results/RESULTS.md
└── docs/SQL_CONCEPTS.md
```

The SQL ideas used (JOIN, CTE, RANK, LAG) are explained in plain words in [`docs/SQL_CONCEPTS.md`](docs/SQL_CONCEPTS.md).

## How to reproduce
1. Download the dataset from Kaggle and extract the 2024 options file and the spot file.
2. Run `scripts/extract_expiry.py` (expect `53991`).
3. From the spot file, keep only the rows dated 2024-01-01 to 2024-01-04 (1,444 rows).
4. Import both into SQLite as `nifty50_expiry_2024_01_04` and `nifty50_spot_2024_01_01_to_04`.
5. Run `sql/NIFTY50_Options_Analysis.sql`.

## Possible next steps
Repeat for other expiries to see which patterns repeat. Compare expiry-day and non-expiry-day volume.
