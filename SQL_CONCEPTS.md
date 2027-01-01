# SQL concepts used in this project

Plain-language notes, with where each idea appears in `sql/NIFTY50_Options_Analysis.sql`.

## 1. JOIN (queries 4.1 and 4.2)
**What it does:** combines rows from two tables where a column matches.
**Here:** options rows and spot (index) rows are matched on the same minute: `ON s.datetime = o.datetime`. This lets each option row be compared with the index level at that minute.

- `INNER JOIN` keeps only rows that match in both tables. 51,975 of 53,991 option rows matched.
- `LEFT JOIN` keeps every option row, and spot columns are NULL where there is no match. I used it in 4.1 to count how many rows did not match (2,016, all in the 15:16-15:29 minutes because the spot file ends at 15:15).

**Why it matters:** without checking the match rate, you can silently lose data in an INNER JOIN.

## 2. CTE - Common Table Expression (queries 2.6 and 3.3)
**What it does:** `WITH name AS (...)` creates a temporary named result that the next query can use. It makes long queries readable, step by step.
**Here (3.3):** first `strike_volume` totals volume per strike and type, then `ranked` adds ranks, then the final SELECT keeps the top 5.
A CTE gives the same answer as a subquery. It is just easier to read.

## 3. RANK() window function (query 3.3)
**What it does:** numbers rows 1, 2, 3 ... by a chosen order, without collapsing them like GROUP BY does.
**Here:** `RANK() OVER (PARTITION BY option_type ORDER BY total_volume DESC)`
- `PARTITION BY option_type` restarts the ranking separately for CE and PE.
- `ORDER BY total_volume DESC` puts the highest volume at rank 1.
- If two rows tie, they share a rank and the next rank is skipped (1, 1, 3). `ROW_NUMBER()` would never tie.

## 4. LAG() window function (query 2.6)
**What it does:** reads a value from the previous row in the same group.
**Here:** `LAG(volume) OVER (PARTITION BY strike, option_type, SUBSTR(datetime,1,10) ORDER BY datetime)` gives the previous minute's volume for the same contract on the same day.
- Partitioning by date means the first minute of a day is not compared with the previous day's last minute. That first row gets NULL, so it is excluded with `WHERE prev_volume IS NOT NULL`.
- **Purpose:** to test whether volume is cumulative or per-minute. It fell versus the previous minute in 51.2% of comparisons. Cumulative volume would almost never fall, so volume is per-minute.

## 5. Other techniques
- `CASE WHEN`: counting zero, negative and flat rows; defining ATM / ITM / OTM.
- `HAVING`: filtering groups after GROUP BY (contract-days with fewer than 375 bars).
- `SUM(SUM(volume)) OVER (PARTITION BY day)`: share of each day's volume (4.2).
- `WHERE volume >= 0`: excludes the one negative record from volume totals without deleting it.

## Likely interview questions
1. **Why did you rebuild your sample?** The first 50,000 rows contained all calls but only part of the puts, because of the file's ordering. The CE/PE comparison would have been wrong.
2. **How did you handle the negative volume?** Flagged it, tested whether neighbouring minutes were normal, excluded it from volume totals, did not delete or edit it. I do not claim to know the cause.
3. **Why LEFT JOIN in 4.1?** To count unmatched rows instead of silently dropping them.
4. **RANK vs ROW_NUMBER?** RANK gives ties the same number and skips ahead, ROW_NUMBER never ties.
5. **What are the limits of your findings?** One expiry, four days, volume units not fully documented, and the spot join covers 91-96% of each day's volume.
6. **How did you define ATM?** My own working rule: a strike within 50 points of the index at that minute.
